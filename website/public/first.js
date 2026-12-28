/* Runs before anything is drawn. It's a file of its own because our pages don't allow scripts inside them. */
// A kitchen opens dark straight away, from the last time it was open on this phone.
try { if (document.documentElement.hasAttribute('data-sides') && localStorage.getItem('malete-side') === 'food') { document.documentElement.setAttribute('data-side', 'food'); document.querySelector('meta[name=theme-color]').setAttribute('content', '#4b1a1e'); } } catch (e) {}
// If the page is still empty after a while, say so.
setTimeout(function () { var a = document.getElementById('app'); if (a && !a.firstChild) a.innerHTML = '<div class="late"><h1>Still opening</h1><p>If nothing happens, your connection may be slow or your browser too old. Update Chrome in the Play Store, or open this page in another browser.</p></div>'; }, 9000);
