// A silk ribbon in the logo's two colours: blue on one side, gold on the other. Plain WebGL, no library.
window.Ribbon = function (canvas, opt = {}) {
  const gl = canvas.getContext('webgl', { antialias: true, alpha: true, premultipliedAlpha: true, powerPreference: 'low-power' });
  if (!gl) return null;
  const U = 260; const V = 28;
  const vs = `
attribute vec2 p; uniform float t,asp,shape,lift; uniform vec2 off; varying vec3 n; varying vec2 q; varying vec3 w;
vec3 path(float u){ float x=mix(-2.1,2.1,u);
  vec3 a=vec3(x, -.66+1.08*smoothstep(.1,.95,u)+.3*sin(u*7.2-1.3+t*.2)*(1.-u*.25), .5*sin(u*5.1+t*.25));
  vec3 b=vec3(x, .2*sin(u*4.4+t*.25)+.05*sin(u*9.+t*.2), .25*cos(u*3.6+t*.3));
  return mix(a,b,shape);}
vec3 surf(vec2 s){ float u=s.x; vec3 c=path(u); float e=.004; vec3 T=normalize(path(u+e)-path(u-e));
  float tw=.3+1.95*sin(u*7.4+.6+t*.24)+.25*sin(u*15.+t*.4); 
  vec3 up=normalize(cross(T,vec3(0.,0.,1.))); vec3 o=normalize(cross(T,up));
  float wd=(.2+.16*sin(3.14159*u))*(1.+.14*sin(t*.3+u*5.));
  float v=s.y; float bend=.16*sin(v*2.2+u*7.+t*.5);
  return c+(up*cos(tw)+o*sin(tw))*v*wd+(o*cos(tw)-up*sin(tw))*bend*wd; }
void main(){ q=p; vec3 s=surf(p); float e=.006; vec3 a=surf(p+vec2(e,0.))-s, b=surf(p+vec2(0.,e*4.))-s;
  n=normalize(cross(a,b)); w=s; float z=s.z-3.4; float f=2.55;
  float k=max(.62,min(1.,asp/1.5)); vec2 xy=(s.xy*vec2(1.,1.)+vec2(0.,lift))*f*k+off*-z*.0;
  gl_Position=vec4((xy.x+off.x*2.)/asp*1.15,xy.y+off.y*2.,z*-.1-.2,-z*.75); }`;
  const fs = `
precision highp float; varying vec3 n; varying vec2 q; varying vec3 w; uniform float t,fade;
void main(){ vec3 N=normalize(n); bool front=!gl_FrontFacing;
  vec3 Vw=normalize(vec3(0.,0.,3.4)-w); if(dot(N,Vw)<0.)N=-N; vec3 L=normalize(vec3(-.45,.85,.75)); vec3 L2=normalize(vec3(.9,-.2,.5));
  float d=.5+.5*dot(N,L); float fr=pow(1.-abs(dot(N,Vw)),2.4); vec3 H=normalize(L+Vw); float sp=pow(max(dot(N,H),0.),46.); float sp2=pow(max(dot(N,normalize(L2+Vw)),0.),18.);
  vec3 blue=mix(vec3(.01,.03,.34),vec3(.06,.22,.95),smoothstep(.32,.84,d)); blue=mix(blue,vec3(.33,.66,1.),smoothstep(.8,1.,d)*.6+fr*.38);
  vec3 gold=mix(vec3(.78,.32,.0),vec3(1.,.68,.05),smoothstep(.25,.85,d)); gold=mix(gold,vec3(1.,.84,.42),smoothstep(.84,1.,d)*.55+fr*.2);
  vec3 c=front?blue:gold; 
  c+=sp*.42*(front?vec3(.75,.88,1.):vec3(.6,.5,.4))+sp2*(front?.16:.04);
  float th=sin(q.y*150.+sin(q.x*9.)*2.); c*=1.+.014*th;
  float ed=smoothstep(1.,.965,abs(q.y)); float a=ed*smoothstep(0.,.05,q.x)*smoothstep(1.,.95,q.x)*fade; if(a<.01)discard;
  gl_FragColor=vec4(min(c,1.)*a,a); }`;
  const sh = (k, s) => { const o = gl.createShader(k); gl.shaderSource(o, s); gl.compileShader(o); if (!gl.getShaderParameter(o, gl.COMPILE_STATUS)) console.error(gl.getShaderInfoLog(o)); return o; };
  const pr = gl.createProgram(); gl.attachShader(pr, sh(gl.VERTEX_SHADER, vs)); gl.attachShader(pr, sh(gl.FRAGMENT_SHADER, fs)); gl.linkProgram(pr); if (!gl.getProgramParameter(pr, gl.LINK_STATUS)) return null; gl.useProgram(pr);
  const P = []; const I = []; for (let i = 0; i <= U; i++) for (let j = 0; j <= V; j++) P.push(i / U, (j / V) * 2 - 1);
  for (let i = 0; i < U; i++) for (let j = 0; j < V; j++) { const a = i * (V + 1) + j; const b = a + V + 1; I.push(a, b, a + 1, b, b + 1, a + 1); }
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(P), gl.STATIC_DRAW); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(I), gl.STATIC_DRAW);
  const loc = gl.getAttribLocation(pr, 'p'); gl.enableVertexAttribArray(loc); gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
  const u = (k) => gl.getUniformLocation(pr, k); const uu = { t: u('t'), asp: u('asp'), shape: u('shape'), lift: u('lift'), off: u('off'), fade: u('fade') };
  gl.enable(gl.DEPTH_TEST); gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); gl.clearColor(0, 0, 0, 0);
  const st = { shape: opt.shape || 0, x: opt.x || 0, y: opt.y || 0, lift: opt.lift || 0, fade: 1, t: opt.t || 2 };
  const size = () => { const r = Math.min(devicePixelRatio || 1, innerWidth < 800 ? 1.5 : 1.75); const w = Math.round(canvas.clientWidth * r); const h = Math.round(canvas.clientHeight * r); if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; } };
  const draw = () => { size(); gl.viewport(0, 0, canvas.width, canvas.height); gl.clear(16640); gl.uniform1f(uu.t, st.t); gl.uniform1f(uu.asp, canvas.width / canvas.height); gl.uniform1f(uu.shape, st.shape); gl.uniform1f(uu.lift, st.lift); gl.uniform2f(uu.off, st.x, st.y); gl.uniform1f(uu.fade, st.fade); gl.drawElements(gl.TRIANGLES, I.length, gl.UNSIGNED_SHORT, 0); };
  let run = false; let last = 0; let raf; const loop = (n) => { if (!run) return; st.t += Math.min(0.05, (n - last) / 1000) * 1.1; last = n; draw(); raf = requestAnimationFrame(loop); };
  draw();
  if (!opt.still && 'IntersectionObserver' in window) new IntersectionObserver(([e]) => { const on = e.isIntersecting; if (on && !run) { run = true; last = performance.now(); raf = requestAnimationFrame(loop); } else if (!on) { run = false; cancelAnimationFrame(raf); } }).observe(canvas);
  addEventListener('resize', draw);
  return { st, draw };
};
