// Módulo de cafetería: productos del menú, registro de ventas y resumen diario.
export async function renderCafeteria({db,role,target,money,escape,notice}) {
  const canEdit = role === 'admin' || role === 'encargada';
  const today = new Date();
  const localDate = `${today.getFullYear()}-${String(today.getMonth()+1).padStart(2,'0')}-${String(today.getDate()).padStart(2,'0')}`;
  const dayStart = new Date(`${localDate}T00:00:00`);
  const dayEnd = new Date(dayStart);
  dayEnd.setDate(dayEnd.getDate()+1);
  const [menuResponse, salesResponse] = await Promise.all([
    db.from('menu_items').select('id,nombre,precio,activo').eq('activo',true).order('nombre'),
    db.from('ventas_cafeteria').select('id,producto,cantidad,precio_unitario,metodo_pago,created_at')
      .gte('created_at',dayStart.toISOString()).lt('created_at',dayEnd.toISOString())
      .order('created_at',{ascending:false}).limit(1000)
  ]);
  if(menuResponse.error) throw menuResponse.error;
  if(salesResponse.error) throw salesResponse.error;
  const items = menuResponse.data || [];
  const sales = salesResponse.data || [];
  const sum = sales.reduce((acc,s)=>acc + Number(s.cantidad)*Number(s.precio_unitario),0);
  const units = sales.reduce((acc,s)=>acc+Number(s.cantidad),0);
  const partial = sales.length === 1000;
  target.innerHTML = `
    <h2>Cafetería · Ventas del día</h2>
    <p class="muted">Fecha local: ${escape(localDate)}. Los precios se guardan en cada venta como valor histórico.</p>
    <div class="cards">
      <article class="card"><div>Ingresos registrados hoy</div><div class="metric">${money(sum)}</div></article>
      <article class="card"><div>Ventas registradas hoy</div><div class="metric">${sales.length}${partial?'+':''}</div></article>
      <article class="card"><div>Unidades vendidas hoy</div><div class="metric">${units}${partial?'+':''}</div></article>
    </div>
    ${partial?notice('Se muestran como máximo 1.000 ventas del día; los totales pueden estar incompletos.','notice error'):''}
    ${canEdit ? `<section class="box">
      <h2>Registrar venta</h2>
      <form id="cafSaleForm">
        <div class="fields">
          <label>Tipo de registro<select id="cafMode"><option value="menu">Producto del menú</option><option value="manual">Venta manual / producto extra</option></select></label>
          <label id="cafMenuWrap">Producto del menú<select name="item" id="cafItem">${items.map(i=>`<option value="${i.id}">${escape(i.nombre)} · ${money(i.precio)}</option>`).join('')}</select></label>
          <label id="cafManualWrap" hidden>Nombre del producto extra<input id="cafManualName" maxlength="120" placeholder="Ej. Adición de leche"></label>
          <label>Cantidad<input name="cantidad" id="cafQty" type="number" min="1" step="1" value="1" required></label>
          <label>Precio unitario (COP)<input id="cafPrice" type="number" min="0" step="0.01" required readonly></label>
          <label>Método de pago<select name="metodo_pago"><option>Efectivo</option><option>Transferencia</option><option>Otro</option></select></label>
          <label>Observaciones (opcional)<input name="observaciones" maxlength="300"></label>
        </div>
        <p><strong>Total de la venta: <span id="cafTotal"></span></strong></p>
        <button id="cafSubmit" type="submit">Guardar venta en Supabase</button>
        <div id="cafMsg" role="status"></div>
      </form>
    </section>` : notice('Tu usuario tiene permiso de solo lectura.')}
    <section class="box" style="margin-top:16px">
      <h2>Ventas registradas hoy</h2>
      <div class="tablewrap"><table><thead><tr><th>Hora</th><th>Producto</th><th>Cantidad</th><th>Precio unitario</th><th>Total</th><th>Pago</th></tr></thead>
      <tbody>${sales.length?sales.map(s=>`<tr><td>${escape(new Date(s.created_at).toLocaleTimeString('es-CO',{hour:'2-digit',minute:'2-digit'}))}</td><td>${escape(s.producto)}</td><td>${escape(s.cantidad)}</td><td>${money(s.precio_unitario)}</td><td>${money(Number(s.cantidad)*Number(s.precio_unitario))}</td><td>${escape(s.metodo_pago)}</td></tr>`).join(''):'<tr><td colspan="6">No hay ventas registradas hoy.</td></tr>'}</tbody></table></div>
    </section>
    <p class="hint">Resumen operativo preliminar. No reemplaza la contabilidad ni la facturación electrónica DIAN.</p>`;
  const form = target.querySelector('#cafSaleForm');
  if(!form) return;
  const itemInput = form.querySelector('#cafItem');
  const modeInput = form.querySelector('#cafMode');
  const manualName = form.querySelector('#cafManualName');
  const qtyInput = form.querySelector('#cafQty');
  const priceInput = form.querySelector('#cafPrice');
  const totalOutput = form.querySelector('#cafTotal');
  const updateTotal = () => {
    const item = items.find(x=>String(x.id)===itemInput.value);
    const qty = Number(qtyInput.value);
    if(modeInput.value==='menu') priceInput.value = item ? Number(item.precio) : '';
    const price=Number(priceInput.value);
    totalOutput.textContent = Number.isSafeInteger(qty) && qty>0 && priceInput.value!=='' && Number.isFinite(price) && price>=0 ? money(price*qty) : '—';
  };
  modeInput.addEventListener('change',()=>{const manual=modeInput.value==='manual';form.querySelector('#cafMenuWrap').hidden=manual;form.querySelector('#cafManualWrap').hidden=!manual;manualName.required=manual;priceInput.readOnly=!manual;priceInput.value=manual?'':(items.find(x=>String(x.id)===itemInput.value)?.precio??'');updateTotal()});
  itemInput.addEventListener('change',updateTotal);
  priceInput.addEventListener('input',updateTotal);
  qtyInput.addEventListener('input',updateTotal);
  if(!items.length){modeInput.value='manual';modeInput.querySelector('option[value="menu"]').disabled=true;modeInput.dispatchEvent(new Event('change'));}
  updateTotal();
  form.addEventListener('submit',async e=>{
    e.preventDefault();
    const item = items.find(x=>String(x.id)===itemInput.value);
    const qty = Number(qtyInput.value);
    const msg = form.querySelector('#cafMsg');
    const manual=modeInput.value==='manual';
    const productName=manual?manualName.value.trim():item?.nombre;
    const unitPrice=manual?Number(priceInput.value):Number(item?.precio);
    if(!productName || productName.length>120 || !Number.isSafeInteger(qty) || qty<=0 || !Number.isFinite(unitPrice) || unitPrice<0 || (manual && priceInput.value==='')){msg.innerHTML=notice('Escribe un producto, una cantidad y un precio válidos.','notice error');return;}
    const button=form.querySelector('#cafSubmit');
    button.disabled=true;
    try {
      const {error} = await db.from('ventas_cafeteria').insert({
        producto:productName,cantidad:qty,precio_unitario:unitPrice,
        metodo_pago:new FormData(form).get('metodo_pago'),
        observaciones:new FormData(form).get('observaciones')||null
      });
      if(error) throw error;
      await renderCafeteria({db,role,target,money,escape,notice});
      target.insertAdjacentHTML('afterbegin',notice('Venta guardada correctamente en Supabase.','notice success'));
    } catch(err) {msg.innerHTML=notice('No se pudo guardar la venta: '+err.message,'notice error');button.disabled=false;}
  });
}

