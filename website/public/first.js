/* Runs before anything is drawn. It's a file of its own because our pages don't allow scripts inside them. */
// A kitchen opens dark straight away, from the last time it was open on this phone.
try { if (document.documentElement.hasAttribute('data-sides') && localStorage.getItem('malete-side') === 'food') { document.documentElement.setAttribute('data-side', 'food'); document.querySelector('meta[name=theme-color]').setAttribute('content', '#4b1a1e'); } } catch (e) {}
// On a weak network a part of the page may not arrive. It's asked for again twice, and after that we say so.
var late = function (title) { var a = document.getElementById('app'); if (a && !a.firstChild) a.innerHTML = '<div class="late"><h1>' + title + '</h1><p>Your connection may be slow, or your browser too old. You can update Chrome in the Play Store.</p><a class="btn" href="">Try again</a></div>'; };
addEventListener('error', function (e) {
  var t = e.target; if (!t || !(t.tagName === 'SCRIPT' && t.type === 'module' || t.tagName === 'LINK' && t.rel === 'stylesheet')) return;
  var n = 9; try { n = +(sessionStorage.getItem('malete-again') || 0); sessionStorage.setItem('malete-again', n + 1); } catch (x) {}
  if (n < 2) setTimeout(function () { location.reload(); }, 1200 * (n + 1)); else late('This page didn’t open');
}, true);
setTimeout(function () { try { if (document.getElementById('app').firstChild) sessionStorage.removeItem('malete-again'); } catch (x) {} late('Still opening'); }, 9000);
