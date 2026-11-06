export async function renderEspeciales({db,role,target,money,escape,notice}) {
  const {data,error}=await db.from('movimientos_cafe').select('*').order('created_at',{ascending:false}).limit(200);
  if(error)throw error;
  const rows=data||[];
  const canEdit=role==='admin'||role==='encargada';
  target.innerHTML=`<div class="row"><h2>Registrar compra o venta de productos especiales</h2><span class="pill">${rows.length} registros mostrados</span></div>
  ${canEdit?`<div class="box"><form id="especialForm"><div class="fields">
  <label>Tipo<select name="tipo" id="especialTipo" required><option>Compra</option><option>Venta</option></select></label>
  <label id="especialTerceroLabel">Proveedor<input name="cliente_proveedor" maxlength="150" required placeholder="Nombre del proveedor"></label>
  <label>Nombre del producto o variedad<input name="variedad" maxlength="150" required placeholder="Ej. Café Borbón Rosado"></label>
  <label>Presentación<select id="especialPresentacion"><option value="250">250 g</option><option value="500">500 g</option><option value="1000">1000 g</option><option value="otra">Otra medida</option></select></label><label id="especialGramosWrap" hidden>Gramos por bolsa<input name="gramos_bolsa" id="especialGramos" type="number" min="0.001" step="any" value="250" required></label>
  <label>Cantidad de bolsas<input name="cantidad_bolsas" id="especialBolsas" type="number" min="1" step="1" required placeholder="Ej. 4"></label>
  <label>Valor total (COP)<input name="valor_total" id="especialValor" type="number" min="0" step="0.01" required></label>
  <label>Observaciones<input name="observaciones" placeholder="Opcional"></label>
  </div><p class="hint" id="especialResumen">Peso total: 0 kg</p><button type="submit">Guardar registro</button><div id="especialMensaje"></div></form></div>`:notice('Tienes acceso de solo lectura.')}
  <div class="box" style="margin-top:16px"><h2>Registros recientes</h2><div class="tablewrap"><table><thead><tr><th>Tipo</th><th>Cliente o proveedor</th><th>Producto</th><th>Gramos por bolsa</th><th>Bolsas</th><th>Peso total (kg)</th><th>Valor total</th><th>Observaciones</th><th>Fecha</th></tr></thead><tbody>
  ${rows.length?rows.map(r=>`<tr><td>${escape(r.tipo)}</td><td>${escape(r.cliente_proveedor)}</td><td>${escape(r.variedad)}</td><td>${r.gramos_bolsa==null?'—':escape(r.gramos_bolsa)}</td><td>${r.cantidad_bolsas==null?'—':escape(r.cantidad_bolsas)}</td><td>${escape(r.cantidad_kg)}</td><td>${money(r.valor_total)}</td><td>${escape(r.observaciones)}</td><td>${escape(new Date(r.created_at).toLocaleDateString('es-CO',{timeZone:'America/Bogota'}))}</td></tr>`).join(''):`<tr><td colspan="9">Sin registros todavía.</td></tr>`}</tbody></table></div><p class="hint">Los registros anteriores conservan su peso en kg; sus campos de bolsas aparecen con — porque no se registraron originalmente.</p></div>`;
  const form=target.querySelector('#especialForm');if(!form)return;
  const update=()=>{const grams=Number(form.elements.gramos_bolsa.value),bags=Number(form.elements.cantidad_bolsas.value);const kg=grams>0&&bags>0?grams*bags/1000:0;target.querySelector('#especialResumen').textContent=`Peso total: ${kg.toLocaleString('es-CO',{maximumFractionDigits:6})} kg`;};
  form.elements.tipo.onchange=()=>{const venta=form.elements.tipo.value==='Venta';const label=target.querySelector('#especialTerceroLabel');label.firstChild.textContent=venta?'Cliente':'Proveedor';form.elements.cliente_proveedor.placeholder=venta?'Nombre del cliente':'Nombre del proveedor';};
  const pres=form.querySelector('#especialPresentacion');pres.onchange=()=>{const otra=pres.value==='otra';form.querySelector('#especialGramosWrap').hidden=!otra;if(!otra)form.elements.gramos_bolsa.value=pres.value;update()};form.elements.gramos_bolsa.oninput=update;form.elements.cantidad_bolsas.oninput=update;
  form.onsubmit=async e=>{e.preventDefault();const f=new FormData(form),grams=Number(f.get('gramos_bolsa')),bags=Number(f.get('cantidad_bolsas')),value=Number(f.get('valor_total'));if(!Number.isFinite(grams)||grams<=0||!Number.isSafeInteger(bags)||bags<=0||!Number.isFinite(value)||value<0){target.querySelector('#especialMensaje').innerHTML=notice('Revisa los gramos, la cantidad de bolsas y el valor.','notice error');return;}
   const payload={tipo:f.get('tipo'),cliente_proveedor:String(f.get('cliente_proveedor')).trim(),variedad:String(f.get('variedad')).trim(),gramos_bolsa:grams,cantidad_bolsas:bags,cantidad_kg:Math.round(grams*bags)/1000,valor_total:value,observaciones:String(f.get('observaciones')||'').trim()||null};
   if(!payload.cliente_proveedor||!payload.variedad||payload.cantidad_kg<=0){target.querySelector('#especialMensaje').innerHTML=notice('Completa los campos obligatorios.','notice error');return;}
   const button=form.querySelector('[type="submit"]');button.disabled=true;const {error:saveError}=await db.from('movimientos_cafe').insert(payload);if(saveError){target.querySelector('#especialMensaje').innerHTML=notice('No se pudo guardar: '+saveError.message+'. Verifica que ejecutaste la actualización SQL.','notice error');button.disabled=false;}else await renderEspeciales({db,role,target,money,escape,notice});
  };
}
