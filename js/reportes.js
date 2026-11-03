// Etapa 5: reportes operativos. No son estados financieros ni acreditan pagos de trilla.
const COP = new Intl.NumberFormat('es-CO',{style:'currency',currency:'COP',maximumFractionDigits:0});
const TZ = 'America/Bogota';
const MAX_ROWS = 20000;
const fields = {
  ventas_cafeteria:'created_at,producto,cantidad,precio_unitario,metodo_pago',
  movimientos_cafe:'created_at,tipo,valor_total',
  ordenes_trilla:'created_at,estado,valor_servicio',
  gastos:'created_at,area,categoria,valor_total'
};
function colDate(d){return new Intl.DateTimeFormat('en-CA',{timeZone:TZ,year:'numeric',month:'2-digit',day:'2-digit'}).format(d)}
function colHour(d){return Number(new Intl.DateTimeFormat('en-GB',{timeZone:TZ,hour:'2-digit',hourCycle:'h23'}).format(d))}
function addDays(s,n){const d=new Date(s+'T12:00:00Z');d.setUTCDate(d.getUTCDate()+n);return d.toISOString().slice(0,10)}
function rangeFor(period,from,to){const today=colDate(new Date());if(period==='dia')return [today,today];if(period==='semana'){const dow=new Date(today+'T12:00:00Z').getUTCDay();return [addDays(today,-((dow+6)%7)),today]};if(period==='mes')return [today.slice(0,7)+'-01',today];if(period==='personalizado')return [from,to];return [today,today]}
function isoStart(s){return s+'T05:00:00.000Z'} // Colombia UTC−5 todo el año
function safeNum(v){const n=Number(v);return Number.isFinite(n)?n:0}
function sum(rows,fn){return rows.reduce((s,r)=>s+fn(r),0)}
function formatDate(s){return s.split('-').reverse().join('/')}
function escCsv(s){let v=String(s??'');if(/^[\s]*[=+@\-]/.test(v))v="'"+v;return '"'+v.replaceAll('"','""')+'"'}
async function fetchAll(db,table,start,end){let rows=[];for(let offset=0;offset<MAX_ROWS;offset+=1000){const {data,error}=await db.from(table).select(fields[table]).gte('created_at',isoStart(start)).lt('created_at',isoStart(addDays(end,1))).order('created_at',{ascending:true}).range(offset,offset+999);if(error)throw new Error(`${table}: ${error.message}`);rows.push(...(data||[]));if(!data||data.length<1000)return {rows,truncated:false}}return {rows,truncated:true}}
function graphData(period,start,end,ventas){let keys=[];if(period==='dia'){keys=Array.from({length:24},(_,i)=>String(i).padStart(2,'0')+':00')}else{for(let s=start;s<=end;s=addDays(s,1)){keys.push(s);if(keys.length>370)break}}const totals=Object.fromEntries(keys.map(k=>[k,0]));for(const v of ventas){const d=new Date(v.created_at),k=period==='dia'?String(colHour(d)).padStart(2,'0')+':00':colDate(d);if(k in totals)totals[k]+=safeNum(v.cantidad)*safeNum(v.precio_unitario)}return {labels:keys.map(k=>period==='dia'?k:formatDate(k)),values:keys.map(k=>totals[k])}}
function groupActivity(rows,period,start,end){let keys=[];if(period==='dia')keys=Array.from({length:24},(_,i)=>String(i).padStart(2,'0')+':00');else for(let d=start;d<=end;d=addDays(d,1)){keys.push(d);if(keys.length>370)break}const totals=Object.fromEntries(keys.map(k=>[k,0]));for(const r of rows){const date=new Date(r.created_at),key=period==='dia'?String(colHour(date)).padStart(2,'0')+':00':colDate(date);if(key in totals)totals[key]+=safeNum(r.valor)}return {labels:keys.map(k=>period==='dia'?k:formatDate(k)),values:keys.map(k=>totals[k])}}
function tableRows(data,money,escape){return data.map(([label,n])=>`<tr><td>${escape(label)}</td><td>${money(n)}</td></tr>`).join('')}
export async function renderReportes({db,role,target,money,escape,notice}){
  if(!db){target.innerHTML=notice('No hay conexión con Supabase.','notice error');return}
  const today=colDate(new Date());let chart=null;let report=null;
  target.innerHTML=`<div class="report-heading"><div><span class="eyebrow">ANÁLISIS DE OPERACIÓN</span><h2>Reportes y estadísticas</h2><p class="muted">Filtra por fecha, compara ingresos y gastos y descarga los resultados.</p></div><button id="reportExport" class="btn-secondary" disabled>Exportar CSV</button></div>
  <section class="box"><div class="report-controls"><label>Período<select id="reportPeriod"><option value="dia">Hoy</option><option value="semana">Esta semana</option><option value="mes" selected>Este mes</option><option value="personalizado">Fechas personalizadas</option></select></label><label>Desde<input id="reportFrom" type="date" value="${today.slice(0,7)}-01"></label><label>Hasta<input id="reportTo" type="date" value="${today}"></label><label>Actividad para analizar<select id="reportMetric"><option value="caf">Ventas cafetería</option><option value="esp">Ventas cafés especiales</option><option value="compras">Compras de café</option><option value="gastos">Gastos e insumos</option><option value="trilla">Servicios de trilla registrados*</option><option value="todos">Comparar todas las actividades</option></select></label><label>Tipo de gráfico<select id="reportChartType"><option value="bar">Barras</option><option value="line">Líneas</option><option value="doughnut">Circular</option></select></label><button id="reportApply">Actualizar reporte</button></div><p class="hint" id="reportRange"></p></section>
  <div id="reportAlert" aria-live="polite"></div><div id="reportBody"></div>`;
  const $=s=>target.querySelector(s);
  const period=$('#reportPeriod'),from=$('#reportFrom'),to=$('#reportTo'),type=$('#reportChartType'),metric=$('#reportMetric');
  function syncDates(){const custom=period.value==='personalizado';from.disabled=!custom;to.disabled=!custom;if(!custom){const [a,b]=rangeFor(period.value);from.value=a;to.value=b}}
  syncDates();period.onchange=syncDates;
  async function update(){const [start,end]=rangeFor(period.value,from.value,to.value);if(!/^\d{4}-\d{2}-\d{2}$/.test(start)||!/^\d{4}-\d{2}-\d{2}$/.test(end)||start>end){$('#reportAlert').innerHTML=notice('Selecciona un rango de fechas válido.','notice error');return}if((new Date(end)-new Date(start))/86400000>366){$('#reportAlert').innerHTML=notice('Consulta como máximo 366 días por reporte.','notice error');return}
    const btn=$('#reportApply');btn.disabled=true;btn.textContent='Cargando…';$('#reportAlert').innerHTML='';$('#reportRange').textContent=`Del ${formatDate(start)} al ${formatDate(end)} · Zona horaria de Colombia`;
    try{
      const results=await Promise.all(Object.keys(fields).map(t=>fetchAll(db,t,start,end)));const [caf,esp,tri,gastos]=results.map(r=>r.rows);
      // Registros de cuaderno: se muestran por separado para evitar doble conteo con operaciones actuales.
      const {data:historicos,error:errorHistoricos}=await db.from('registros_historicos').select('actividad,tipo,valor,fecha_operacion').gte('fecha_operacion',start).lte('fecha_operacion',end).order('fecha_operacion').limit(20000);
      if(errorHistoricos)throw new Error('Registros históricos: '+errorHistoricos.message);
      const hist=historicos||[];const histIngresos=sum(hist.filter(r=>r.tipo==='Ingreso'),r=>safeNum(r.valor));const histGastos=sum(hist.filter(r=>r.tipo==='Gasto'),r=>safeNum(r.valor));
      const histAreas=['Cafetería','Cafés especiales','Trilla'].map(a=>[a,sum(hist.filter(r=>r.actividad===a&&r.tipo==='Ingreso'),r=>safeNum(r.valor)),sum(hist.filter(r=>r.actividad===a&&r.tipo==='Gasto'),r=>safeNum(r.valor))]);
      const ingresosCaf=sum(caf,r=>safeNum(r.cantidad)*safeNum(r.precio_unitario));
      const ingresosEsp=sum(esp.filter(r=>r.tipo==='Venta'),r=>safeNum(r.valor_total));
      const comprasEsp=sum(esp.filter(r=>r.tipo==='Compra'),r=>safeNum(r.valor_total));
      const gastosTotal=sum(gastos,r=>safeNum(r.valor_total));
      const trillaRegistrada=sum(tri.filter(r=>r.estado!=='Cancelada'),r=>safeNum(r.valor_servicio));
      const ingreso=ingresosCaf+ingresosEsp,egreso=comprasEsp+gastosTotal;
      const pagos={};for(const r of caf){const k=(r.metodo_pago||'Sin especificar').trim();pagos[k]=(pagos[k]||0)+safeNum(r.cantidad)*safeNum(r.precio_unitario)}
      const productos={};for(const r of caf){const k=r.producto||'Sin nombre';const item=productos[k]||(productos[k]={uds:0,valor:0});item.uds+=safeNum(r.cantidad);item.valor+=safeNum(r.cantidad)*safeNum(r.precio_unitario)}
      const top=Object.entries(productos).sort((a,b)=>b[1].valor-a[1].valor).slice(0,7);
      const daily=graphData(period.value,start,end,caf);
      const breakdown=[['Ventas cafetería',ingresosCaf],['Ventas cafés especiales',ingresosEsp],['Compras de café',comprasEsp],['Gastos e insumos',gastosTotal],['Servicios de trilla registrados*',trillaRegistrada]];
      const datasets={caf:{name:'Ventas cafetería',rows:caf.map(r=>({...r,valor:safeNum(r.cantidad)*safeNum(r.precio_unitario)}))},esp:{name:'Ventas cafés especiales',rows:esp.filter(r=>r.tipo==='Venta').map(r=>({...r,valor:safeNum(r.valor_total)}))},compras:{name:'Compras de café',rows:esp.filter(r=>r.tipo==='Compra').map(r=>({...r,valor:safeNum(r.valor_total)}))},gastos:{name:'Gastos e insumos',rows:gastos.map(r=>({...r,valor:safeNum(r.valor_total)}))},trilla:{name:'Servicios de trilla registrados*',rows:tri.filter(r=>r.estado!=='Cancelada').map(r=>({...r,valor:safeNum(r.valor_servicio)}))}};
      report={start,end,caf,esp,tri,gastos,ingresosCaf,ingresosEsp,comprasEsp,gastosTotal,trillaRegistrada,ingreso,egreso,pagos,top,daily,breakdown,datasets};
      const kpis=[['Ingresos registrados',ingreso],['Ventas de cafetería',ingresosCaf],['Ventas cafés especiales',ingresosEsp],['Egresos registrados',egreso],['Diferencia simple',ingreso-egreso],['Servicios de trilla registrados*',trillaRegistrada]];
      $('#reportBody').innerHTML=`<div class="report-kpis">${kpis.map(([l,v])=>`<div class="report-kpi"><small>${escape(l)}</small><strong>${money(v)}</strong></div>`).join('')}</div>
      <div class="report-grid"><section class="box"><h3 id="chartTitle">Ventas de cafetería por fecha</h3><div class="report-chart-wrap"><canvas id="reportChart" role="img" aria-label="Gráfico de ventas"></canvas></div><div id="reportChartFallback"></div></section>
      <section class="box"><h3>Resumen por actividad</h3><div class="tablewrap"><table class="report-table"><thead><tr><th>Concepto</th><th>Valor</th></tr></thead><tbody>${tableRows([['Ventas cafetería',ingresosCaf],['Ventas cafés especiales',ingresosEsp],['Compras de café',comprasEsp],['Gastos e insumos',gastosTotal],['Servicios de trilla registrados*',trillaRegistrada]],money,escape)}</tbody></table></div><p class="hint">*Trilla: valores de órdenes no canceladas; no se suman a ingresos porque el esquema actual no registra su pago.</p></section></div>
      <section class="box"><h3>Movimientos históricos digitalizados · Cuadernos</h3><p class="hint">Se muestran por separado de los movimientos actuales para evitar duplicaciones. Fecha original de la operación.</p><div class="tablewrap"><table><thead><tr><th>Actividad</th><th>Ingresos</th><th>Gastos</th></tr></thead><tbody>${histAreas.map(([a,i,g])=>`<tr><td>${escape(a)}</td><td>${money(i)}</td><td>${money(g)}</td></tr>`).join('')}<tr><th>Total histórico</th><th>${money(histIngresos)}</th><th>${money(histGastos)}</th></tr></tbody></table></div><p class="hint">Diferencia histórica simple: ${money(histIngresos-histGastos)}. No se suma automáticamente a los indicadores operativos actuales.</p></section>
      <div class="report-grid"><section class="box"><h3>Productos más vendidos · Cafetería</h3><div class="tablewrap"><table><thead><tr><th>Producto</th><th>Unidades</th><th>Valor</th></tr></thead><tbody>${top.length?top.map(([p,v])=>`<tr><td>${escape(p)}</td><td>${v.uds}</td><td>${money(v.valor)}</td></tr>`).join(''):'<tr><td colspan="3">No hay ventas en este período.</td></tr>'}</tbody></table></div></section><section class="box"><h3>Métodos de pago · Cafetería</h3><div class="tablewrap"><table class="report-table"><thead><tr><th>Método</th><th>Valor</th></tr></thead><tbody>${Object.keys(pagos).length?tableRows(Object.entries(pagos),money,escape):'<tr><td colspan="2">Sin movimientos.</td></tr>'}</tbody></table></div></section></div>
      <p class="report-note">Reporte operativo basado en fechas de registro, no un estado financiero oficial. Los ingresos de cafetería corresponden a ventas registradas (incluidos pedidos por mesa marcados como pagados). Las ventas de cafés especiales no tienen verificación independiente de cobro. No se calculan impuestos, costos de inventario, devoluciones, retiros de caja ni cartera. La diferencia simple no equivale a utilidad neta.</p>`;
      $('#reportExport').disabled=false;
      if(hist.length===20000)$('#reportAlert').innerHTML=notice('Los registros históricos alcanzaron el límite de 20.000; su resumen puede estar incompleto.','notice error');
      if(results.some(r=>r.truncated))$('#reportAlert').innerHTML=notice('Atención: se alcanzó el límite de 20.000 registros por tabla. Los totales pueden estar incompletos.','notice error');
      await draw();
    }catch(e){report=null;$('#reportExport').disabled=true;$('#reportBody').innerHTML='';$('#reportAlert').innerHTML=notice('No se pudo cargar el reporte: '+e.message,'notice error')}finally{btn.disabled=false;btn.textContent='Actualizar reporte'}
  }
  async function draw(){
    if(!report)return;
    if(chart){chart.destroy();chart=null}
    const kind=type.value,selected=metric.value,circular=kind==='doughnut',canvas=$('#reportChart');
    const activity=report.datasets[selected];
    $('#chartTitle').textContent=selected==='todos'?'Comparación de actividades':(activity?.name||'Actividad')+' · '+(circular?'distribución':'evolución');
    let labels=[],values=[];
    if(selected==='todos'||circular){
      const chosen=selected==='todos'?report.breakdown:[[activity.name,activity.rows.reduce((a,r)=>a+r.valor,0)]];
      if(selected==='todos'){labels=chosen.map(x=>x[0]);values=chosen.map(x=>x[1])}
      else {
        // Para el circular de una actividad, desglosar por día (u hora si se consulta Hoy).
        const grouped=groupActivity(activity.rows,period.value,report.start,report.end);
        labels=grouped.labels;values=grouped.values;
      }
    }else{const grouped=groupActivity(activity.rows,period.value,report.start,report.end);labels=grouped.labels;values=grouped.values}
    try{
      const {default:Chart}=await import('https://cdn.jsdelivr.net/npm/chart.js@4.4.8/auto/+esm');
      if(!canvas.isConnected)return;
      chart=new Chart(canvas,{type:kind,data:{labels,datasets:[{label:activity?.name||'Valor registrado (COP)',data:values,backgroundColor:circular?labels.map((_,i)=>['#e77d24','#7b5037','#dfa75b','#569b7b','#9c75a8','#4c8db1'][i%6]):'#e77d24',borderColor:'#a85317',borderWidth:kind==='line'?2:1,borderRadius:kind==='bar'?5:0,tension:.25,fill:false}]},options:{responsive:true,maintainAspectRatio:false,plugins:{legend:{display:circular},tooltip:{callbacks:{label:ctx=>`${ctx.label}: ${COP.format(typeof ctx.parsed==='number'?ctx.parsed:ctx.parsed?.y??0)}`}}},scales:circular?{}:{y:{beginAtZero:true,ticks:{callback:v=>COP.format(v)}},x:{ticks:{maxTicksLimit:12}}}}});
    }catch(e){canvas.hidden=true;$('#reportChartFallback').innerHTML='<p class="hint">No se pudo cargar la biblioteca de gráficos. Los totales y tablas siguen disponibles; verifica tu conexión a internet.</p>'}
  }
  metric.onchange=()=>{const c=$('#reportChart');if(c)c.hidden=false;const f=$('#reportChartFallback');if(f)f.innerHTML='';draw()};
  type.onchange=()=>{const c=$('#reportChart');if(c)c.hidden=false;const fallback=$('#reportChartFallback');if(fallback)fallback.innerHTML='';draw()};
  $('#reportApply').onclick=update;
  $('#reportExport').onclick=()=>{if(!report)return;const rows=[['Concepto','Valor COP'],['Ingresos cafetería',report.ingresosCaf],['Ventas cafés especiales',report.ingresosEsp],['Compras cafés especiales',report.comprasEsp],['Gastos e insumos',report.gastosTotal],['Servicios trilla registrados (pago no verificado)',report.trillaRegistrada],['Ingresos registrados',report.ingreso],['Egresos registrados',report.egreso],['Diferencia simple',report.ingreso-report.egreso],[],['Producto','Unidades','Ventas COP'],...report.top.map(([p,v])=>[p,v.uds,v.valor])];const csv='\uFEFF'+rows.map(r=>r.map(escCsv).join(';')).join('\r\n');const url=URL.createObjectURL(new Blob([csv],{type:'text/csv;charset=utf-8'}));const a=document.createElement('a');a.href=url;a.download=`anaranjado-reporte-${report.start}-${report.end}.csv`;a.click();setTimeout(()=>URL.revokeObjectURL(url),1500)};
  await update();
}
