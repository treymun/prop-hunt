const $=id=>document.getElementById(id)
const reduce=matchMedia('(prefers-reduced-motion: reduce)')
const pick=n=>crypto.getRandomValues(new Uint32Array(1))[0]%n
const clamp=(x,a,b)=>Math.max(a,Math.min(b,x))
const listen=(el,fn)=>new IntersectionObserver(([e])=>fn(e.isIntersecting),{rootMargin:'120px'}).observe(el)
const waitFor=el=>new Promise(resolve=>listen(el,v=>v&&resolve()))
const pitch=document.querySelector('.pitch')
async function copy(s,button){
 const old=button.textContent
 try{await navigator.clipboard.writeText(s);button.textContent='Copied!';setTimeout(()=>button.textContent=old,1900)}
 catch{prompt('Copy this link',s)}
}
const publicURL='https://treymun.github.io/prop-hunt/'
$('invite').onclick=()=>copy(publicURL,$('invite'))
const sky=document.querySelector('.landscape')
const ambience=new Audio()
ambience.loop=true;ambience.volume=.23
let audible=false
function weather(){
 const fixed=map>=6&&map<=8
 $('climate').hidden=fixed
 $('weatherNote').textContent=fixed?'Zombies · ':'Weather preview · '
 if(fixed){audible=false;sky.dataset.weather='fixed';sky.querySelector('.weatherFX').replaceChildren()}
 else if(sky.dataset.weather==='fixed'){sky.dataset.weather=document.querySelector('[data-sky][aria-pressed=true]').dataset.sky;document.querySelector('[data-sky][aria-pressed=true]').click();return}
 const m=fixed?'night':sky.dataset.weather
 $('skyLabel').textContent=$('scenery').alt.replace(' — ',', ')+', '+m
 const src=({snow:'snow_loop',rain:'rain_loop'})[m]||((map===4||map>=9)?'amb_outdoor_loop':'amb_indoor_loop')
 if(audible){
  if(ambience.getAttribute('src')!==src+'.ogg')ambience.src=src+'.ogg'
  ambience.play().catch(e=>{if(e.name!=='AbortError'){$('ambience').textContent='Audio unavailable';audible=false}})
 }else ambience.pause()
 $('ambience').textContent=audible?'Ambience on':'Ambience off'
 $('ambience').setAttribute('aria-pressed',audible)
}
document.addEventListener('mapchange',weather)
$('ambience').onclick=()=>{audible=!audible;if(audible)$('film').pause();weather()}
$('film').addEventListener('play',()=>{if(audible){audible=false;weather()}})
for(const b of document.querySelectorAll('[data-sky]'))b.onclick=()=>{
 const mode=b.dataset.sky
 for(const e of document.querySelectorAll('[data-sky]'))e.setAttribute('aria-pressed',e===b)
 sky.dataset.weather=mode
 const fx=sky.querySelector('.weatherFX')
 fx.replaceChildren()
 if(['rain','snow'].includes(mode))for(let i=0;i<122;i++){
  const particle=document.createElement('i'),wet=mode==='rain'
  const size=wet?1:2+pick(6)
  particle.style.cssText='--rest:'+pick(100)+'%;left:'+pick(106)+'%;width:'+size+'px;height:'+(wet?14+pick(18):size)+'px;opacity:'+(2+pick(6))/10+';rotate:'+(wet?7:0)+'deg;animation-duration:'+(wet?.45+pick(6)*.08:3.3+pick(6))+'s;animation-delay:-'+pick(100)/10+'s'
  fx.append(particle)
 }
 weather()
}
let finds=0,toast
const hiding=[
 ['.steps article:first-child .still',6,'right:3%;bottom:-11%','The first hiding lesson has an extra chair.'],
 ['.lineup figure:nth-child(2) .portrait',3,'bottom:0;left:2%', 'Look for a red hat in the lineup.'],
 ['.notes article:last-child',5,'right:8%;bottom:-14%;width:15%', 'Check the notes left by the ghosts.']
]
const hiddenPlayers=hiding.map(([selector,id,style],i)=>{
 const area=document.querySelector(selector)
 area.style.position='relative'
 const b=document.createElement('button');b.className='suspect';b.style.cssText=style
 b.setAttribute('aria-label','Investigate the '+['armchair','gnome','teddy bear'][i])
 b.innerHTML='<img loading="lazy" src="img/prop'+id+'.webp" alt="">'
 area.append(b)
 b.onclick=()=>{
  if(b.classList.contains('found'))return
  b.classList.add('found');b.querySelector('img').src='img/player'+i+'.webp';b.setAttribute('aria-label','Hidden player found')
  b.disabled=true;finds++
  $('secretCount').textContent=finds+' / 3'
  $('hintText').textContent=''
  clearTimeout(toast)
  $('secretStatus').hidden=finds===3
  $('secretStatus').textContent='Caught one! '+finds+' of 3 players found.'
  toast=setTimeout(()=>$('secretStatus').hidden=true,2200)
  if(finds===3){
   $('parade').innerHTML=[0,1,2].map(i=>'<img alt="" src="img/player'+i+'.webp">').join('')
   $('hint').textContent='See reward';$('reward').showModal()
  }
 }
 return b
})
$('hint').onclick=()=>{
 if(finds===3){$('reward').showModal();return}
 const index=hiddenPlayers.findIndex(b=>!b.disabled)
 $('hintText').textContent=hiding[index][3]
}
const peek=document.createElement('img');peek.id='peek';peek.src='img/peek.webp';peek.alt='';peek.loading='lazy';$('players').append(peek)
const twitch=()=>{if(!reduce.matches)hiddenPlayers[0].animate([{translate:'0'},{translate:'-16% -8%'},{translate:'0'}],{duration:610})}
listen(hiddenPlayers[0],v=>{if(v)twitch()})
let T,items,groups
const cache=new Map()
async function getProp(name){
 const [key,label,cat,dims,parts]=items.find(i=>i[0]===name)
 if(!cache.has(key))cache.set(key,(async()=>{
  const response=await fetch('models/'+key+'.bin')
  if(!response.ok)throw Error('Could not load '+label)
  const buf=await response.arrayBuffer()
  const group=new T.Group();let p=0
  for(const [count,nIdx,nTex,lo,span] of parts){
   const a=new Uint16Array(buf,p,count*5);p+=count*10
   const normal=new Int8Array(buf,p,count*3);p+=count*3;p+=p%2
   const index=new Uint16Array(buf,p,nIdx);p+=nIdx*2
   const tex=await createImageBitmap(new Blob([new Uint8Array(buf,p,nTex)],{type:'image/webp'}),{colorSpaceConversion:'none'})
   p+=nTex;p+=p%2
   const xyz=new Float32Array(count*3),uv=new Float32Array(count*2)
   for(let i=0;i<count;i++)for(let j=0;j<5;j++){
    const v=lo[j]+span[j]*a[i*5+j]/65535
    if(j<3)xyz[i*3+j]=v
    else uv[i*2+j-3]=v
   }
   const geom=new T.BufferGeometry()
   geom.setAttribute('position',new T.BufferAttribute(xyz,3))
   geom.setAttribute('normal',new T.BufferAttribute(normal,3,true))
   geom.setAttribute('uv',new T.BufferAttribute(uv,2))
   geom.setIndex(new T.BufferAttribute(index,1))
   const map=new T.Texture(tex)
   map.colorSpace=T.SRGBColorSpace;map.flipY=false;map.wrapS=map.wrapT=T.RepeatWrapping;map.needsUpdate=true
   const o=new T.Mesh(geom,new T.MeshStandardMaterial({map,roughness:.68,side:T.DoubleSide}))
   o.castShadow=true;o.receiveShadow=true;group.add(o)
  }
  group.name=key;group.userData={dims,label}
  return group
 })().catch(e=>{cache.delete(key);throw e}))
 return (await cache.get(key)).clone()
}
function stage(canvas,fov=34){
 const renderer=new T.WebGLRenderer({canvas,antialias:true,alpha:true,powerPreference:'low-power'})
 const scene=new T.Scene(),cam=new T.PerspectiveCamera(fov,1,.025,100)
 const key=new T.DirectionalLight(0xffe6ce,2.3)
 key.position.set(-3,6,4)
 const rim=new T.DirectionalLight(0xadddff,2.1);rim.position.set(3,3,-4)
 scene.add(key,rim,new T.HemisphereLight(0xfffffa,0xf6be9f,1.59))
 function fit(){
  if(!canvas.clientWidth)return
  let width=canvas.clientWidth,height=canvas.clientHeight
  renderer.setPixelRatio(Math.min(1.7,devicePixelRatio))
  renderer.setSize(width,height,false)
  cam.aspect=width/height;cam.updateProjectionMatrix()
 }
 fit();new ResizeObserver(fit).observe(canvas)
 return {renderer,scene,cam,key,render:()=>renderer.render(scene,cam),fit}
}
function ground(scene,r=1){
 const c=document.createElement('canvas');c.width=c.height=128
 const ctx=c.getContext('2d'),g=ctx.createRadialGradient(64,64,0,64,64,64)
 g.addColorStop(0,'#1008119e');g.addColorStop(1,'#10081100');ctx.fillStyle=g;ctx.fillRect(0,0,128,128)
 const plane=new T.Mesh(new T.PlaneGeometry(2*r,1.12*r),new T.MeshBasicMaterial({transparent:true,map:new T.CanvasTexture(c),depthWrite:false}))
 plane.rotation.x=-Math.PI/2;scene.add(plane);return plane
}
const yawOf=n=>({garden_gnome:1.56,armchair:-1.53,rubber_duck:-.28,teddy_bear:0,book_bag:1.4,tricycle:2})[n]??Math.PI
async function orbit(){
 if(reduce.matches||innerWidth<901||navigator.connection?.saveData)return
 const el=$('orbitCanvas'),{scene,cam,render}=stage(el,32)
 let active=false,dx=0,dy=0
 listen(el,v=>active=v)
 const objs=await Promise.all(['rubber_duck','basketball','potted_flower'].map(getProp))
 scene.add(...objs);cam.position.z=5
 document.addEventListener('pointermove',e=>{
  dx=e.clientX/innerWidth-.5;dy=e.clientY/innerHeight-.5
  if(active&&!reduce.matches)pitch.style.translate=(dx*6)+'px '+(dy*5)+'px'
 })
 let prev=0
 function run(time){
  requestAnimationFrame(run)
  if(!active||reduce.matches||time-prev<34||innerWidth<901)return
  prev=time
  const w=cam.aspect*2.867
  for(const [i,o] of objs.entries()){
   const [x,y,r]=[[.965,-.276,.29],[.021,.252,.184],[.405,.392,.22]][i]
   o.position.set(w*(x-.5)+dx*.123,2.867*y+Math.sin(time*.0019+i)*.029+dy*.072,.04)
   o.rotation.set(.14,yawOf(o.name)+Math.sin(time*.0012+i)*.48+dx*.36,.17*Math.cos(time*.0016+i))
   o.scale.setScalar(r/Math.max(...o.userData.dims))
  }
  render()
 }
 requestAnimationFrame(run)
}
async function gallery(){
 await waitFor($('modelCanvas'))
 const actor=document.createElement('img')
 actor.id='modelActor';actor.hidden=true;actor.alt=''
 $('modelCanvas').after(actor)
 const canvas=$('modelCanvas'),{scene,cam,render,fit}=stage(canvas,33)
 const base=ground(scene,1.6),pivot=new T.Group()
 scene.add(pivot);base.position.y=-.93
 const categories=$('category'),list=$('propSelect')
 groups.forEach((s,i)=>categories.add(new Option(s,i)))
 let yaw=0,lat=.18,zoom=1,drag=null,fly=0,stamp=0,spin=0,model,visible=false,ticket=0
 function reset(){
  lat=.18;zoom=1;yaw=yawOf(list.value)-.23;spin=performance.now()
 }
 function populate(key){
  list.replaceChildren(...items.filter(i=>categories.value==='-1'||String(i[2])===categories.value).map(i=>new Option(i[1],i[0])))
  if(key)list.value=key
 }
 populate('garden_gnome')
 document.dispatchEvent(new CustomEvent('shelfready',{detail:{items,groups}}))
 async function show(){
  const k=list.value,n=++ticket
  $('modelLoad').textContent='Loading…';$('modelLoad').hidden=false
  try{
   const o=await getProp(k)
   if(n!==ticket)return
   reset();actor.hidden=true;canvas.style.visibility='visible'
   const box=new T.Box3().setFromObject(o),ctr=box.getCenter(new T.Vector3()),size=box.getSize(new T.Vector3())
   const r=1.96/Math.max(...size.toArray())
   o.position.copy(ctr).multiplyScalar(-r);o.scale.setScalar(r)
   pivot.clear();pivot.add(o);model=o
   base.position.y=-r*size.y/2-.022
   $('modelTitle').textContent=o.userData.label
   $('catalogNumber').textContent='Prop '+String(items.findIndex(i=>i[0]===k)+1).padStart(3,'0')+' / '+items.length
   $('modelFacts').textContent='In game · '+Math.round(o.userData.dims[1]*100)+' cm tall'
   $('modelLoad').hidden=true;fly=performance.now();stamp=0
  }catch{$('modelLoad').textContent='Model unavailable. Pick another prop.'}
 }
 categories.onchange=()=>{populate();show()}
 list.onchange=show
 function offset(i){list.selectedIndex=(list.selectedIndex+list.length+i)%list.length;show()}
 $('backProp').onclick=()=>offset(-1);$('nextProp').onclick=()=>offset(1)
 $('randomProp').onclick=()=>offset(1+pick(list.length-1))
 $('resetModel').onclick=reset
 function scale(z){zoom=clamp(zoom*z,.68,2.6)}
 $('zoomIn').onclick=()=>scale(1.2);$('zoomOut').onclick=()=>scale(1/1.2)
 $('morph').onclick=()=>{
  if(!$('film').muted)$('film').pause()
  if(roomAudio)fx('morph')
  if(reduce.matches){actor.hidden=!actor.hidden;actor.src='img/peek.webp';canvas.style.visibility=actor.hidden?'visible':'hidden';return}
  actor.hidden=false;actor.className=''
  actor.onload=()=>{
   stamp=performance.now()
   actor.className='burst'
   canvas.animate([{filter:'brightness(2.4)'},{filter:'brightness(1)'}],{delay:1070,duration:390})
  }
  actor.src='img/wave.webp'
  actor.onanimationend=()=>{actor.hidden=true}
 }
 canvas.onpointerdown=e=>{drag=[e.clientX,e.clientY];canvas.setPointerCapture(e.pointerId)}
 canvas.onpointermove=e=>{
  if(!drag)return
  yaw+=(e.clientX-drag[0])*.011;lat=clamp(lat+.01*(e.clientY-drag[1]),-1.12,1.23)
  drag=[e.clientX,e.clientY];spin=Infinity
 }
 canvas.onlostpointercapture=()=>drag=null
 canvas.onkeydown=e=>{
  const action={ArrowLeft:()=>yaw-=.24,ArrowRight:()=>yaw+=.24,ArrowUp:()=>lat=clamp(lat+.16,-1,1.25),ArrowDown:()=>lat=clamp(lat-.16,-1,1.25),'+':()=>scale(1.16),'=':()=>scale(1.16),'-':()=>scale(.86),Home:reset}[e.key]
  if(action){e.preventDefault();spin=Infinity;action()}
 }
 listen(canvas,v=>visible=v)
 function run(t){
  requestAnimationFrame(run)
  if(!visible||!model||document.hidden)return
  let q=stamp?clamp((t-stamp-1060)/420,0,1):1
  const u=reduce.matches?1:clamp((t-fly)/410,0,1)
  pivot.scale.setScalar((.13+.87*(1-(1-u)**3))*(reduce.matches?1:q*(1+.24*Math.sin(q*Math.PI))))
  pivot.rotation.y=yaw+(reduce.matches?0:.34*Math.sin(Math.max(0,t-spin)*.00062)+.93*(1-u)+2*Math.PI*q)
  const d=4.77/zoom
  cam.position.set(0,d*Math.sin(lat),d*Math.cos(lat));cam.lookAt(0,0,0);render()
 }
 await show();fit();requestAnimationFrame(run)
}
let roomAudio=false
function fx(key){
 if(roomAudio){const a=new Audio(key+'.ogg');a.volume=.29;a.play().catch(()=>{})}
}
$('roomSound').onclick=()=>{
 roomAudio=!roomAudio
 $('roomSound').textContent=roomAudio?'Sound on':'Sound off'
 $('roomSound').setAttribute('aria-pressed',roomAudio)
 fx('ui_click_1')
}
const enter=$('enterRoom'),note=$('mission'),rc=$('roomCanvas')
let level=0,best=0,score=0,phase='idle',answer=0,room,targets=[],anchors=[],startAt,limit,deadline,id,watchAt
try{best=Number(localStorage.getItem('prop-hunt-best-1'))||0}catch{}
$('best').textContent='Best '+best
let cardURL
function scoreCard(){
 const c=document.createElement('canvas');c.width=1200;c.height=630
 const ctx=c.getContext('2d')
 ctx.fillStyle='#173933';ctx.fillRect(0,0,1200,630)
 ctx.strokeStyle='#eadcbe';ctx.lineWidth=7;ctx.setLineDash([26,10]);ctx.strokeRect(24,24,1152,582)
 ctx.save();ctx.translate(85,185);ctx.rotate(-.066)
 ctx.fillStyle='#ffde33';ctx.font='124px Marker';ctx.fillText('PROP HUNT',0,0)
 ctx.restore()
 ctx.fillStyle='#f7f0db';ctx.font='50px Barlow';ctx.fillText('THE PRACTICE ROOM    /    3 ROUNDS',89,270)
 ctx.font='158px Barlow';ctx.fillText(score+' PTS',80,430)
 ctx.fillStyle='#ffde33';ctx.font='60px Marker';ctx.fillText('Can you beat me?',80,545)
 const img=document.querySelector('.gnome')
 if(img.naturalWidth)ctx.drawImage(img,826,123,269,414)
 ctx.font='32px Barlow';ctx.fillStyle='#fff';ctx.textAlign='right';ctx.fillText('PROP HUNT  /  WINDOWS',1122,91)
 if(cardURL)URL.revokeObjectURL(cardURL)
 c.toBlob(blob=>{if(blob)cardURL=URL.createObjectURL(blob)})
}
$('saveScore').onclick=()=>{if(!cardURL)return;const a=document.createElement('a');a.href=cardURL;a.download='prop-hunt-'+score+'.png';a.click()}
$('sendScore').onclick=()=>copy('I scored '+score+' in Prop Hunt. Can you beat me? '+publicURL+'#challenge',$('sendScore'))
const pool=['teddy_bear','armchair','garden_gnome','basketball','rubber_duck','book_bag','globe','traffic_cone','toy_chest','potted_flower','lunchbox','cardboard_box','beach_ball','soda_crate','stool','paint_bucket']
async function buildRoom(){
 const st=stage(rc,39),{scene,cam,key,renderer}=st
 scene.background=new T.Color(0x151d37)
 cam.position.set(0,2.34,6.29);cam.lookAt(0,1.38,-.12)
 key.position.set(-2,5,3);key.castShadow=true
 key.shadow.normalBias=.025;key.shadow.mapSize.set(1024,1024)
 renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFShadowMap
 function box(x,y,z,w,h,d,col){
  const b=new T.Mesh(new T.BoxGeometry(w,h,d),new T.MeshStandardMaterial({color:col}))
  scene.add(b);b.position.set(x,y,z);b.receiveShadow=true;return b
 }
 const brown=0x704332
 box(0,-.07,0,13,.12,9,0x914d34)
 for(let i=-4;i<6;i++)box(0,.002,i*.68,13,.015,.66,i%2?0xad6746:0x9b5b40)
 box(0,2,-3.17,14,5,.14,0x416078)
 for(let i=-7;i<8;i++){box(.84*i,2,-3.07,.038,5,.06,0x385469);box(i*.84,.47,-3,.8,.84,.08,0x804c37)}
 for(let y of [.12,.94,4.05])box(0,y,-2.91,14,.095,.13,brown)
 for(let side of [-1,1])box(5.2*side,2,0,.18,5,9,0x925439)
 for(let x of [-3.36,0,3.36]){
  box(x,2.48,-2.98,2.11,2.28,.14,0x261e28)
  box(x,2.48,-2.84,1.88,2.1,.06,0x387ea8).material.emissive.setHex(0x285b8a)
  for(let i=0;i<7;i++){
   let h=.34+.73*Math.sin(i*x+2.3*i+1)**2
   box(x-.77+i*.26,1.46+h/2,-2.77,.26,h,.04,0x21314f)
   for(let j=0;j<2;j++)box(x-.79+i*.26,1.55+h*.35+j*.18,-2.74,.082,.067,.03,0xdda241)
  }
  box(x,2.48,-2.62,.07,2.11,.07,brown);box(x,2.45,-2.62,1.98,.075,.07,brown)
  box(x,1.39,-2.58,2.15,.1,.45,brown)
 }
 box(0,.017,.81,6.7,.035,2.33,0xedd396)
 box(0,.036,.81,6.5,.022,2.17,0x902d35)
 for(let x of [-3,3])box(x,.05,.81,.048,.015,2.1,0xf5b452)
 const light=new T.PointLight(0xffac51,10,8);scene.add(light);light.position.set(-3.8,2.8,1.12)
 const blue=new T.PointLight(0x64cbff,7,6);scene.add(blue);blue.position.set(3.9,2.3,-.15)
 box(0,.69,-1.41,7.1,1.36,1.44,0x523b3c)
 box(0,1.41,-1.41,7.37,.15,1.63,0xbf8154)
 for(let i=-3;i<=3;i++){box(i,.9,-.68,.91,.71,.1,0x80523c);box(i,1.1,-.6,.19,.05,.06,0xffbb57)}
 await Promise.all([['bookshelf',-4.53,-1.92,0,1.35],['potted_plant',4.28,-1.6,0,1.5],['floor_lamp',-3.83,-.33,.13,1.48],['table_lamp',3.23,-1.46,0,1,1.49]].map(async([n,x,z,a,r,y=0])=>{
  const o=await getProp(n);o.position.set(x,y,z);o.rotation.y=a;o.scale.setScalar(r);scene.add(o)
 }))
 st.shades=[];st.click=new T.Raycaster()
 st.fit();return st
}
function badges(){
 for(const [i,o] of targets.entries()){
  const p=anchors[i].clone().project(room.cam),b=$('hits').children[i]
  b.style.left=(50+50*p.x)+'%';b.style.top=clamp(50-50*p.y,8,91)+'%'
 }
}
function status(){
 $('roundNo').textContent='Round '+level+' / 3'
 $('points').textContent=score+' pts'
 $('best').textContent='Best '+best
}
function finish(n){
 if(phase!=='seek')return
 phase='result'
 const remaining=Math.max(0,(deadline-performance.now())/1000)
 const right=n===answer&&remaining>0
 const gain=right?100+Math.ceil(remaining*10):0
 score+=gain
 fx(right?'ui_card':'penalty')
 for(const [i,b] of [...$('hits').children].entries()){
  b.disabled=true;b.className=i===answer?'caught':i===n?'missed':''
  targets[i].position.y=targets[i].userData.floor;targets[i].rotation.z=0
  targets[i].traverse(o=>{if(o.isMesh)o.material.emissive.setHex(i===answer?0x657b12:0)})
 }
 note.textContent=(right?'Caught! +'+gain+' pts. ':n===-1?'Time’s up! ':'Missed! ')+'It was the '+targets[answer].userData.label.toLowerCase()+'.'
 if(level===3){
  phase='done';best=Math.max(score,best)
  try{localStorage.setItem('prop-hunt-best-1',String(best))}catch{}
  scoreCard();$('resultTools').hidden=false
 }
 $('clockFace').textContent=right?'CAUGHT':'REVEALED'
 $('timerBar').style.width='0'
 status();room.render()
 enter.textContent=level===3?'Play again ↻':'Next round →'
 enter.disabled=false;enter.focus({preventScroll:true})
}
function tick(now){
 if(phase!=='seek')return
 const left=Math.max(0,deadline-now)
 $('timerBar').style.width=100*left/limit+'%'
 $('clockFace').textContent=(left/1000).toFixed(1)+'s'
 const o=targets[answer]
 const u=clamp(((now-startAt)%(1740+level*70)-505)/(860-level*140),0,1)
 const j=Math.sin(Math.PI*u)
 if(!reduce.matches){
  o.position.y=o.userData.floor+.29*j;o.rotation.z=.21*Math.sin(2*Math.PI*u)
 }else o.traverse(m=>{if(m.isMesh)m.material.emissive.setHex(j>.12?0xf4be20:0)})
 room.render()
 if(!left)return finish(-1)
 id=requestAnimationFrame(tick)
}
enter.onclick=async()=>{
 if(enter.disabled)return
 if(phase==='done'||phase==='idle'){score=level=0}
 enter.disabled=true;enter.textContent='Setting up…';phase='loading';$('resultTools').hidden=true
 $('film').pause()
 if(audible){audible=false;weather()}
 $('challenge').scrollIntoView({block:'center',behavior:'instant'})
 try{
  await ready
  if(!room)room=await buildRoom()
  const order=pool.slice()
  for(let k=order.length-1;k>0;k--){const j=pick(k+1);[order[k],order[j]]=[order[j],order[k]]}
  const count=4+level
  const fresh=await Promise.all(order.slice(0,count).map(getProp))
  level++
  for(const o of [...targets,...room.shades]){room.scene.remove(o);o.traverse(m=>{if(m.isMesh)m.material.dispose()})}
  for(const o of room.shades){o.geometry.dispose();o.material.map.dispose()}
  room.shades=[];anchors=[];targets=fresh
  rc.hidden=false;$('roomStill').hidden=true;$('clockFace').hidden=false
  $('hits').replaceChildren();room.fit()
  for(const [i,o] of targets.entries()){
   const rear=i<Math.floor(count/2),rowSize=rear?Math.floor(count/2):Math.ceil(count/2)
   const x=((i-(rear?0:Math.floor(count/2)))/(rowSize-1)-.5)*(rear?4.05:3.68)
   const floor=rear?1.49:.055,z=rear?-1.22:.95
   o.position.set(x,floor,z);o.userData.floor=floor
   o.scale.setScalar((rear?1.39:1.17)/Math.max(...o.userData.dims))
   o.rotation.y=yawOf(o.name)+x*.089
   o.traverse(m=>{if(m.isMesh)m.material=m.material.clone()})
   room.scene.add(o)
   const shade=ground(room.scene,.79);shade.position.set(x,floor+.008,z);room.shades.push(shade)
   anchors.push(new T.Vector3(x,floor-.075,z+.49))
   const b=document.createElement('button')
   b.textContent=i+1;b.setAttribute('aria-label',(i+1)+'. '+o.userData.label);b.onclick=()=>finish(i)
   $('hits').append(b)
  }
  room.render();badges();answer=pick(count)
  startAt=performance.now();limit=11000-level*2000;deadline=startAt+limit;phase='seek'
  note.textContent=reduce.matches?'Which object lights up? Tap it or press its number.':'Which object moved? Tap it or press its number.'
  enter.textContent='Hunting…';status();fx('ui_click_1');id=requestAnimationFrame(tick)
 }catch(e){
  phase='idle';enter.disabled=false;enter.textContent='Try 3D again'
  note.textContent='The 3D room couldn’t load. Quick play is open below.'
  $('classic').open=true
 }
}
rc.addEventListener('click',e=>{
 if(phase!=='seek')return
 const box=rc.getBoundingClientRect()
 room.click.setFromCamera({x:(e.clientX-box.left)/box.width*2-1,y:1-2*(e.clientY-box.top)/box.height},room.cam)
 const hit=room.click.intersectObjects(targets,true)[0]
 if(hit){
  let o=hit.object
  while(o&&!targets.includes(o))o=o.parent
  if(o)finish(targets.indexOf(o))
 }
})
window.addEventListener('resize',()=>{if(room&&targets.length){room.fit();room.render();badges()}})
window.addEventListener('keydown',e=>{
 if(phase==='seek'&&!e.repeat&&!e.ctrlKey&&!e.altKey&&!e.metaKey&&/^[1-6]$/.test(e.key)&&Number(e.key)<=targets.length&&!e.target.matches('select,input,textarea')&&!document.querySelector('dialog[open]')){
  e.stopImmediatePropagation();finish(Number(e.key)-1)
 }
},true)
document.addEventListener('visibilitychange',()=>{
 if(document.hidden){watchAt=performance.now();ambience.pause()}
 else{
  if(phase==='seek'&&watchAt){const delta=performance.now()-watchAt;startAt+=delta;deadline+=delta;watchAt=null}
  if(audible)weather()
 }
})
async function init(){
 const [lib,res]=await Promise.all([import('./three.module.js'),fetch('catalog.json').then(r=>r.json())])
 T=lib;items=res.items;groups=res.groups
}
const ready=init()
ready.then(()=>{
 orbit().catch(()=>{})
 gallery().catch(()=>$('modelLoad').textContent='Enable WebGL to view the 3D collection.')
}).catch(()=>$('modelLoad').textContent='The 3D collection needs a browser with WebGL.')

