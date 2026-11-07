export async function renderMesas({db,role,target,money,escape,notice}){
 const {data,error}=await db.from('mesas').select('*').order('id');if(error)throw error;
 const rows=data||[];
 target.innerHTML=`<h2>Mesas y códigos QR</h2><p class="muted">Crea mesas y copia el enlace individual para generar su QR. Una mesa desactivada no acepta pedidos.</p>${role==='admin'?`<form id="newMesa" class="box"><label>Nombre de la mesa<input name="nombre" maxlength="60" placeholder="Mesa 1" required></label><button>Agregar mesa</button><div id="mesaMsg"></div></form>`:''}<div class="cards">${rows.map(m=>`<article class="card"><h3>${escape(m.nombre)}</h3><p>${m.activa?'Activa':'Desactivada'}</p><div class="qr" id="qr-${m.id}"></div><p class="hint">Enlace único para esta mesa</p><button data-copy="${m.id}">Copiar enlace</button>${role==='admin'?`<button data-edit="${m.id}">Editar nombre</button><button data-toggle="${m.id}">${m.activa?'Desactivar':'Activar'}</button>`:''}</article>`).join('')}</div><p class="hint">Los QR solo funcionarán para clientes cuando publiques el sitio con una dirección HTTPS permanente. No imprimas QR que apunten a localhost.</p>`;
 const base=location.origin+location.pathname;
 for(const m of rows){const url=`${base}?mesa=${encodeURIComponent(m.token)}`;const el=target.querySelector(`#qr-${m.id}`);if(window.QRCode){new window.QRCode(el,{text:url,width:156,height:156});}else el.textContent='QR no disponible; puedes copiar el enlace.';}
 target.querySelectorAll('[data-copy]').forEach(b=>b.onclick=async()=>{const m=rows.find(x=>String(x.id)===b.dataset.copy);const url=`${base}?mesa=${encodeURIComponent(m.token)}`;try{await navigator.clipboard.writeText(url);b.textContent='Enlace copiado';}catch{window.prompt('Copia el enlace:',url)}});
 const form=target.querySelector('#newMesa');if(form)form.onsubmit=async e=>{e.preventDefault();const nombre=new FormData(form).get('nombre').trim();const {error}=await db.from('mesas').insert({nombre});if(error)target.querySelector('#mesaMsg').innerHTML=notice(error.message,'notice error');else await renderMesas({db,role,target,money,escape,notice})};
 target.querySelectorAll('[data-edit]').forEach(b=>b.onclick=async()=>{const m=rows.find(x=>String(x.id)===b.dataset.edit);const nombre=prompt('Nombre de la mesa:',m.nombre)?.trim();if(!nombre)return;const {error}=await db.from('mesas').update({nombre}).eq('id',m.id);if(error)alert(error.message);else await renderMesas({db,role,target,money,escape,notice})});
 target.querySelectorAll('[data-toggle]').forEach(b=>b.onclick=async()=>{const m=rows.find(x=>String(x.id)===b.dataset.toggle);const {error}=await db.from('mesas').update({activa:!m.activa}).eq('id',m.id);if(error)alert(error.message);else await renderMesas({db,role,target,money,escape,notice})});
}
export async function renderPedidos({db,role,target,money,escape,notice}){
 const {data,error}=await db.from('pedidos_mesa').select('id,estado,total,created_at,mesas(nombre),pedido_detalles(producto,descripcion,cantidad,precio_unitario)').order('created_at',{ascending:false}).limit(500);
 if(error)throw error;
 const rows=data||[];
 // Día operativo en Colombia; evita usar UTC, que cambia la fecha a las 7 p. m.
 const dayKey=d=>new Intl.DateTimeFormat('en-CA',{timeZone:'America/Bogota',year:'numeric',month:'2-digit',day:'2-digit'}).format(new Date(d));
 const today=dayKey(new Date());
 const pending=p=>!['Pagado','Cancelado'].includes(p.estado);
 const tabs=[['hoy','Hoy'],['pendientes','Pendientes'],['historial','Historial']];
 target.innerHTML=`<div class="row"><h2>Pedidos por mesa</h2><button id="refreshOrders">Actualizar pedidos</button></div><p class="muted">Los pedidos de hoy comienzan en cero cada día. Los anteriores se conservan para reportes. Los pendientes de días anteriores siguen visibles en Pendientes.</p><nav class="category-chips" id="orderTabs">${tabs.map(([k,n])=>`<button type="button" class="chip ${k==='hoy'?'active':''}" data-order-tab="${k}">${n}</button>`).join('')}</nav><div id="orderCards" class="cards"></div><div id="pedidoMsg"></div>`;
 const draw=tab=>{
  const list=rows.filter(p=>tab==='hoy'?dayKey(p.created_at)===today:tab==='pendientes'?pending(p):true);
  const counts={hoy:rows.filter(p=>dayKey(p.created_at)===today).length,pendientes:rows.filter(p=>pending(p)).length,historial:rows.length};
  target.querySelectorAll('[data-order-tab]').forEach(b=>{const label=tabs.find(x=>x[0]===b.dataset.orderTab)?.[1];b.textContent=`${label} (${counts[b.dataset.orderTab]})`});
  target.querySelector('#orderCards').className='order-admin-grid';
  target.querySelector('#orderCards').innerHTML=list.map(p=>{
   const old=dayKey(p.created_at)!==today&&pending(p);
   const details=(p.pedido_detalles||[]).map(d=>`<div class="order-product"><div class="order-product-main"><strong>${escape(d.producto)}</strong>${d.descripcion?`<div class="order-description">${escape(d.descripcion)}</div>`:''}<small>${money(d.precio_unitario)} por unidad</small></div><div class="order-product-qty">× ${Number(d.cantidad)}</div><strong class="order-product-price">${money(Number(d.cantidad)*Number(d.precio_unitario))}</strong></div>`).join('');
   return `<article class="order-admin-card"><header class="order-admin-head"><div><div class="order-number">Pedido #${p.id}</div><h3>${escape(p.mesas?.nombre||'Mesa')}</h3><div class="order-date">${escape(new Date(p.created_at).toLocaleString('es-CO',{timeZone:'America/Bogota'}))}</div></div><span class="order-state ${p.estado==='Pagado'?'order-state-paid':p.estado==='Cancelado'?'order-state-cancelled':''}">${escape(p.estado)}</span></header>${old?'<div class="order-warning">⚠ Pedido pendiente de un día anterior</div>':''}<div class="order-section-label">PRODUCTOS DEL PEDIDO</div><div class="order-products">${details||'<p>No hay productos registrados.</p>'}</div><div class="order-total"><span>Total del pedido</span><strong>${money(p.total)}</strong></div>${!pending(p)||role==='consulta'?'':`<div class="order-controls"><label>Estado del pedido<select id="estado-${p.id}"><option value="" selected disabled>Selecciona estado</option><option>Preparando</option><option>Entregado</option><option>Pagado</option><option>Cancelado</option></select></label><label>Método de pago<select id="pago-${p.id}"><option>Efectivo</option><option>Transferencia</option><option>Otro</option></select></label></div><button class="order-update" data-save="${p.id}">Guardar cambios</button>`}</article>`;
  }).join('')||'<p class="muted">No hay pedidos en esta sección.</p>';
  target.querySelectorAll('[data-save]').forEach(b=>b.onclick=async()=>{const id=Number(b.dataset.save),estado=target.querySelector(`#estado-${id}`).value,metodo=target.querySelector(`#pago-${id}`).value;if(!estado){alert('Selecciona el estado del pedido.');return}if(estado==='Pagado'&&!confirm('¿Confirmas que ya recibiste el pago? Se registrará como venta.'))return;b.disabled=true;const {error}=await db.rpc('actualizar_pedido_mesa',{p_id:id,p_estado:estado,p_metodo_pago:estado==='Pagado'?metodo:null});if(error){target.querySelector('#pedidoMsg').innerHTML=notice(error.message,'notice error');b.disabled=false}else await renderPedidos({db,role,target,money,escape,notice})});
 };
 target.querySelector('#refreshOrders').onclick=()=>renderPedidos({db,role,target,money,escape,notice});
 target.querySelectorAll('[data-order-tab]').forEach(b=>b.onclick=()=>{target.querySelectorAll('[data-order-tab]').forEach(x=>x.classList.toggle('active',x===b));draw(b.dataset.orderTab)});
 draw('hoy');
}
export async function renderMenuMesa({db,token,app,money,escape,notice}){
 const {data,error}=await db.from('menu_items').select('id,nombre,descripcion,precio,categoria,imagen_url').eq('activo',true).order('nombre');
 if(error){app.innerHTML=notice('No se pudo cargar el menú: '+error.message,'notice error');return}
 const {data:catRows,error:catError}=await db.from('menu_categorias').select('nombre').eq('activa',true).order('nombre');
 if(catError){app.innerHTML=notice('No se pudieron cargar las categorías: '+catError.message,'notice error');return}
 const active=new Set((catRows||[]).map(c=>c.nombre));
 const items=(data||[]).filter(i=>active.has(i.categoria||'Otros')),cart=new Map();
 const categories=['Todos',...new Set(items.map(i=>i.categoria||'Otros'))];
 let selected='Todos',sent=false;
 app.innerHTML=`<section class="hero"><div><span class="eyebrow">CAFETERÍA ANARANJADO</span><h1>Haz tu pedido desde la mesa</h1><p>Explora nuestras categorías, agrega productos y envía tu pedido. El pago se realiza con la encargada.</p></div><div class="hero-art">☕</div></section>
 <nav class="category-chips" id="mesaCategorias" aria-label="Categorías del menú">${categories.map(c=>`<button type="button" class="chip ${c==='Todos'?'active':''}" data-category="${escape(c)}">${escape(c)}</button>`).join('')}</nav>
 <div id="mesaProductos" class="product-grid"></div>
 <section class="box" id="mesaCarrito"><h2>Tu pedido</h2><div id="cartItems" class="muted">Aún no has seleccionado productos.</div><p id="cartTotal"><strong>Total: ${money(0)}</strong></p><button id="sendOrder" type="button">Enviar pedido a cafetería</button><div id="orderMsg" role="status" aria-live="polite"></div></section>`;
 const renderCart=()=>{
  let total=0;
  const lines=[...cart].map(([id,qty])=>{const i=items.find(p=>p.id===id);if(!i)return '';const subtotal=Number(i.precio)*qty;total+=subtotal;return `<div class="mesa-cart-line"><div><strong>${escape(i.nombre)}</strong><div class="muted">${escape(i.categoria||'Otros')} · ${money(i.precio)} c/u</div></div><div class="mesa-cart-actions"><button type="button" class="btn-secondary" data-cart-minus="${i.id}" aria-label="Quitar una unidad de ${escape(i.nombre)}">−</button><strong>${qty}</strong><button type="button" class="btn-secondary" data-cart-plus="${i.id}" aria-label="Añadir una unidad de ${escape(i.nombre)}">+</button><strong>${money(subtotal)}</strong></div></div>`});
  app.querySelector('#cartItems').innerHTML=lines.join('')||'<p class="muted">Aún no has seleccionado productos.</p>';
  app.querySelector('#cartTotal').innerHTML=`<strong>Total: ${money(total)}</strong>`;
  app.querySelectorAll('[data-cart-minus],[data-cart-plus]').forEach(b=>b.onclick=()=>{if(sent)return;const id=Number(b.dataset.cartMinus||b.dataset.cartPlus),qty=(cart.get(id)||0)+(b.hasAttribute('data-cart-plus')?1:-1);if(qty<=0)cart.delete(id);else if(qty<=30)cart.set(id,qty);renderCart();renderProducts()});
 };
 const renderProducts=()=>{
  const visible=items.filter(i=>selected==='Todos'||(i.categoria||'Otros')===selected);
  app.querySelector('#mesaProductos').innerHTML=visible.map(i=>`<article class="product-card mesa-product">${i.imagen_url?`<img src="${escape(i.imagen_url)}" alt="${escape(i.nombre)}" loading="lazy">`:'<div class="product-placeholder">☕</div>'}<div class="product-info"><span class="category-label">${escape(i.categoria||'Otros')}</span><h3>${escape(i.nombre)}</h3><p class="muted">${escape(i.descripcion||'Sin descripción adicional')}</p><div class="mesa-product-bottom"><strong>${money(i.precio)}</strong><div class="mesa-quantity"><button type="button" class="btn-secondary" data-minus="${i.id}" ${sent?'disabled':''} aria-label="Quitar ${escape(i.nombre)}">−</button><span>${cart.get(i.id)||0}</span><button type="button" data-plus="${i.id}" ${sent?'disabled':''} aria-label="Añadir ${escape(i.nombre)}">+</button></div></div></div></article>`).join('')||'<p>No hay productos disponibles en esta categoría.</p>';
  app.querySelectorAll('[data-plus],[data-minus]').forEach(b=>b.onclick=()=>{if(sent)return;const id=Number(b.dataset.plus||b.dataset.minus),qty=(cart.get(id)||0)+(b.hasAttribute('data-plus')?1:-1);if(qty<=0)cart.delete(id);else if(qty<=30)cart.set(id,qty);renderProducts();renderCart()});
 };
 app.querySelectorAll('[data-category]').forEach(button=>button.addEventListener('click',()=>{
  selected=button.dataset.category;
  app.querySelectorAll('[data-category]').forEach(b=>b.classList.toggle('active',b===button));
  renderProducts();
 }));
 renderProducts();renderCart();
 app.querySelector('#sendOrder').onclick=async()=>{
  const msg=app.querySelector('#orderMsg');
  if(sent)return;
  if(!cart.size){msg.innerHTML=notice('Selecciona al menos un producto.');return}
  const btn=app.querySelector('#sendOrder');btn.disabled=true;
  const {data,error}=await db.rpc('crear_pedido_mesa',{p_token:token,p_items:[...cart].map(([id,cantidad])=>({id,cantidad}))});
  if(error){msg.innerHTML=notice('No se pudo enviar el pedido: '+error.message,'notice error');btn.disabled=false}
  else{sent=true;renderProducts();renderCart();btn.hidden=true;msg.innerHTML=notice(`Pedido #${data} enviado. Espera la confirmación del personal. Paga directamente en la cafetería.`,'notice success')}
 };
}

