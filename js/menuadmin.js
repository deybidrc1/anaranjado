export async function renderMenuAdmin({db,role,target,money,escape,notice}){
 const {data,error}=await db.from('menu_items').select('*').order('nombre');if(error)throw error;
 const rows=data||[],canEdit=['admin','encargada'].includes(role);
 const catResponse=await db.from('menu_categorias').select('id,nombre,activa').order('nombre');
 if(catResponse.error)throw new Error('No se pudieron cargar las categorías. Ejecuta primero sql/etapa13_categorias_menu.sql en Supabase. '+catResponse.error.message);
 const cats=catResponse.data||[];
 const opts=(current)=>cats.filter(c=>c.activa||c.nombre===current).map(c=>`<option value="${escape(c.nombre)}" ${c.nombre===current?'selected':''}>${escape(c.nombre)}${c.activa?'':' (oculta)'}</option>`).join('');
 target.innerHTML=`<div class="section-head"><div><h2>Productos del menú</h2><p class="muted">Registra cada variedad como un producto independiente (por ejemplo, Bourbon Rosado o Geisha), elige la categoría Cafés y marca Disponible o Agotado. Las variedades agotadas no se podrán pedir desde las mesas.</p></div></div>
 ${canEdit?`<section class="box"><div class="row"><div><h3>Gestionar categorías</h3><p class="muted">Crea, renombra u oculta categorías. Los productos conservan su información.</p></div></div><form id="categoryForm" class="menu-cat-form"><label>Nueva categoría<input name="nombre" maxlength="80" placeholder="Ej. Desayunos" required></label><button type="submit">+ Agregar categoría</button></form><div id="categoryMsg" role="status"></div><div class="menu-cat-list">${cats.map(c=>`<div class="menu-cat-row"><span>${escape(c.nombre)} <small>${c.activa?'Visible':'Oculta'}</small></span><div><button type="button" class="btn-secondary" data-rename-cat="${c.id}">Editar nombre</button><button type="button" class="btn-secondary" data-toggle-cat="${c.id}">${c.activa?'Ocultar':'Mostrar'}</button></div></div>`).join('')}</div></section><section class="box"><h3 id="menuFormTitle">Agregar producto</h3><form id="menuProductForm"><input name="id" type="hidden"><div class="fields"><label>Nombre<input name="nombre" maxlength="120" required></label><label>Categoría<select name="categoria">${opts('Cafés')}</select></label><label>Precio (COP)<input name="precio" type="number" min="0" step="0.01" required></label><label>Imagen (JPG, PNG o WebP, máximo 2 MB)<input name="imagen" type="file" accept="image/jpeg,image/png,image/webp"></label><label>Descripción<input name="descripcion" maxlength="300"></label><label>Disponibilidad<select name="activo"><option value="true">Disponible</option><option value="false">Agotado</option></select></label></div><button type="submit">Guardar producto</button><button type="button" id="resetProduct" class="btn-secondary">Nuevo producto</button><div id="menuMsg"></div></form></section>`:''}
 <div class="product-grid">${rows.map(r=>`<article class="product-card">${r.imagen_url?`<img src="${escape(r.imagen_url)}" alt="${escape(r.nombre)}" loading="lazy">`:'<div class="product-placeholder">☕</div>'}<div class="product-info"><span class="category-label">${escape(r.categoria||'Otros')}</span><h3>${escape(r.nombre)}</h3><p class="muted">${escape(r.descripcion||'')}</p><div class="row"><strong>${money(r.precio)}</strong><span class="pill">${r.activo?'Disponible':'Agotado'}</span></div>${canEdit?`<button data-edit-product="${r.id}" class="btn-secondary">Editar</button>`:''}</div></article>`).join('')||'<p>No hay productos todavía.</p>'}</div>`;
 const categoryForm=target.querySelector('#categoryForm');
 if(categoryForm){
  const catMsg=target.querySelector('#categoryMsg');
  const refresh=()=>renderMenuAdmin({db,role,target,money,escape,notice});
  categoryForm.onsubmit=async e=>{e.preventDefault();const name=categoryForm.elements.nombre.value.trim();if(!name)return;
   if(cats.some(c=>c.nombre.toLocaleLowerCase('es')===name.toLocaleLowerCase('es'))){catMsg.innerHTML=notice('Esta categoría ya existe.','notice error');return;}
   const btn=categoryForm.querySelector('button');btn.disabled=true;
   const {error}=await db.from('menu_categorias').insert({nombre:name});if(error){catMsg.innerHTML=notice('No se pudo agregar: '+error.message,'notice error');btn.disabled=false;}else await refresh();};
  target.querySelectorAll('[data-rename-cat]').forEach(b=>b.onclick=async()=>{const c=cats.find(x=>String(x.id)===b.dataset.renameCat);const name=prompt('Nuevo nombre para la categoría:',c.nombre);if(name===null||name.trim()===c.nombre)return;
   if(!name.trim()){catMsg.innerHTML=notice('El nombre no puede estar vacío.','notice error');return;}
   b.disabled=true;const {error}=await db.rpc('renombrar_categoria_menu',{p_id:c.id,p_nombre:name.trim()});if(error){catMsg.innerHTML=notice('No se pudo renombrar: '+error.message,'notice error');b.disabled=false;}else await refresh();});
  target.querySelectorAll('[data-toggle-cat]').forEach(b=>b.onclick=async()=>{const c=cats.find(x=>String(x.id)===b.dataset.toggleCat);b.disabled=true;const {error}=await db.from('menu_categorias').update({activa:!c.activa}).eq('id',c.id);if(error){catMsg.innerHTML=notice('No se pudo cambiar visibilidad: '+error.message,'notice error');b.disabled=false;}else await refresh();});
 }
 const form=target.querySelector('#menuProductForm');if(!form)return;
 const reset=()=>{form.reset();form.elements.id.value='';target.querySelector('#menuFormTitle').textContent='Agregar producto'};
 target.querySelector('#resetProduct').onclick=reset;
 target.querySelectorAll('[data-edit-product]').forEach(b=>b.onclick=()=>{const r=rows.find(x=>String(x.id)===b.dataset.editProduct);for(const k of ['id','nombre','categoria','precio','descripcion','activo'])form.elements[k].value=k==='activo'?String(r.activo):r[k]??'';target.querySelector('#menuFormTitle').textContent='Editar producto';form.scrollIntoView({behavior:'smooth',block:'start'})});
 form.onsubmit=async e=>{e.preventDefault();const f=new FormData(form),id=f.get('id'),file=f.get('imagen');let imagen_url=id?rows.find(x=>String(x.id)===String(id))?.imagen_url:null;
 const msg=target.querySelector('#menuMsg'),btn=form.querySelector('button[type="submit"]');btn.disabled=true;msg.textContent='Guardando producto…';
 try{
 if(file&&file.size){if(file.size>2097152||!['image/jpeg','image/png','image/webp'].includes(file.type))throw new Error('La imagen debe ser JPG, PNG o WebP y pesar máximo 2 MB.');const ext=({'image/jpeg':'jpg','image/png':'png','image/webp':'webp'})[file.type];const name=`${crypto.randomUUID()}.${ext}`;const up=await db.storage.from('productos').upload(name,file,{contentType:file.type,upsert:false});if(up.error)throw up.error;imagen_url=db.storage.from('productos').getPublicUrl(name).data.publicUrl;}
 const payload={nombre:String(f.get('nombre')).trim(),categoria:f.get('categoria'),precio:Number(f.get('precio')),descripcion:f.get('descripcion')||null,activo:f.get('activo')==='true',imagen_url};
 const response=id?await db.from('menu_items').update(payload).eq('id',id):await db.from('menu_items').insert(payload);if(response.error)throw response.error;
 await renderMenuAdmin({db,role,target,money,escape,notice});
 }catch(err){msg.innerHTML=notice('No se pudo guardar: '+err.message,'notice error');btn.disabled=false}
 };
}
