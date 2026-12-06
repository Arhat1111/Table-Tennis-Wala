/* Table Tennis Wala: global catalogue search. No external search service. */
(() => {
  const dialog = document.createElement('dialog');
  dialog.className = 'ttw-search-dialog';
  dialog.setAttribute('aria-labelledby','ttw-search-title');
  dialog.innerHTML = `<div class="ttw-search-inner"><div class="ttw-search-heading"><h2 id="ttw-search-title">Search products</h2><button type="button" class="ttw-search-close" aria-label="Close search">×</button></div><form class="ttw-search-form" role="search"><input type="search" id="ttw-global-query" aria-label="Search product names, brands or categories" placeholder="Search rackets, rubbers, brands…" autocomplete="off"><button type="submit">Search</button></form><p class="ttw-search-status" role="status" aria-live="polite">Enter a product name, brand or category.</p><div class="ttw-search-results"></div></div>`;
  document.body.append(dialog);
  const input = dialog.querySelector('input');
  const results = dialog.querySelector('.ttw-search-results');
  const status = dialog.querySelector('.ttw-search-status');
  const normalize = value => String(value || '').normalize('NFKD').toLowerCase().replace(/[^a-z0-9]+/g,' ').trim();
  let opener, timer, limit = 30;
  function render() {
    const query = normalize(input.value);
    results.replaceChildren();
    if (!query) { status.textContent = 'Enter a product name, brand or category.'; return; }
    const words = query.split(/\s+/);
    const products = typeof getProducts === 'function' ? getProducts() : [];
    const matches = products.filter(p => words.every(w => normalize(`${p.name} ${p.brand} ${p.category} ${p.id}`).includes(w)));
    matches.sort((a,b) => Number(normalize(b.name).startsWith(query)) - Number(normalize(a.name).startsWith(query)) || String(a.name).localeCompare(String(b.name)));
    status.textContent = matches.length ? `${matches.length} matching product${matches.length===1?'':'s'}` : 'No matching products. Try a different name or brand.';
    for (const p of matches.slice(0,limit)) {
      const a = document.createElement('a'); a.className = 'ttw-search-result'; a.href = 'product.html?id='+encodeURIComponent(p.id);
      const name = document.createElement('span'); const title = document.createElement('strong'); title.textContent = p.name; const meta = document.createElement('small'); meta.textContent = `${p.brand} · ${p.category}`; name.append(title,meta);
      const price = document.createElement('span'); price.className='ttw-search-price'; price.textContent = p.outOfStock ? 'Out of stock' : formatPrice(p.price); a.append(name,price); results.append(a);
    }
    if(matches.length > limit) { const more = document.createElement('button'); more.type='button'; more.className='ttw-search-more'; more.textContent='Show more results'; more.addEventListener('click',()=>{ limit+=30; render(); }); results.append(more); }
  }
  function open(button) {
    opener = button;
    const toggle = document.getElementById('navToggle'); if(toggle) toggle.checked=false;
    if(!dialog.open) dialog.showModal(); input.focus(); render();
    window.ttwCloudSync?.pullProducts?.().catch(error=>console.warn('Search catalogue refresh failed',error));
  }
  document.querySelectorAll('.ttw-global-search-trigger').forEach(button => button.addEventListener('click',()=>open(button)));
  dialog.querySelector('.ttw-search-close').addEventListener('click',()=>dialog.close());
  dialog.addEventListener('click',e=>{if(e.target===dialog)dialog.close();});
  dialog.addEventListener('close',()=>opener?.focus());
  input.addEventListener('input',()=>{limit=30;clearTimeout(timer);timer=setTimeout(render,100);});
  dialog.querySelector('form').addEventListener('submit',e=>{e.preventDefault();clearTimeout(timer);render();results.querySelector('a')?.focus();});
  document.addEventListener('ttw:cloud-products-updated',()=>{if(dialog.open)render();});
})();
