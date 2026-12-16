(()=>{
 const id=s=>document.getElementById(s)
 const motion=matchMedia('(prefers-reduced-motion: reduce)')
 const head=id('masthead'),toggle=id('menuToggle'),links=id('links')
 function menu(open){
  toggle.setAttribute('aria-expanded',String(open))
  head.classList.toggle('isOpen',open)
 }
 toggle.onclick=()=>menu(toggle.getAttribute('aria-expanded')!=='true')
 document.addEventListener('click',e=>{if(!head.contains(e.target)||e.target.closest('a'))menu(false)})
 document.addEventListener('keydown',e=>{
  if(e.key==='Escape'&&head.classList.contains('isOpen')){menu(false);toggle.focus()}
 })
 head.addEventListener('focusout',e=>{if(e.relatedTarget&&!head.contains(e.relatedTarget))menu(false)})
 const nav=[...links.children].map(el=>[el,id(el.hash.slice(1))])
 function mark(){
  let active=nav.filter(([,s])=>s.getBoundingClientRect().top<innerHeight*.32).at(-1)
  if(id('join').getBoundingClientRect().top<innerHeight*.45)active=null
  for(const pair of nav){
   if(pair===active)pair[0].setAttribute('aria-current','location')
   else pair[0].removeAttribute('aria-current')
  }
 }
 let queued=false
 addEventListener('scroll',()=>{if(!queued)requestAnimationFrame(()=>{mark();queued=false});queued=true},{passive:true})
 addEventListener('resize',()=>{if(innerWidth>960)menu(false);mark()})
 mark()
 // Hover previews use a single image, independent of the playing stream.
 const film=id('film'),tip=id('filmTip'),scrub=id('scrub')
 const parts=[[0,'Stakeout'],[4.28,'Hide'],[27.86,'Hunt'],[28.93,'The crew'],[33.75,'The wink'],[36.43,'Decoys'],[45,'The Locker'],[47.14,'Team Deathmatch'],[49.29,'Free for All'],[51.43,'Hold the Room'],[53.57,'Bomb'],[55.71,'Zombies'],[57.86,'Blackhollow Manor'],[62.14,'Station 9 Metro'],[66.43,'Perk break'],[68.57,'Harborlight Pier'],[72.86,'Escape'],[75,'One prop'],[77.14,'Last Stand'],[85.71,'Finale']]
 for(const sec of [4.28,27.86,45,55.71,75,85.71]){
  const m=document.createElement('i')
  m.style.left=sec/90*100+'%';id('ticks').append(m)
 }
 function preview(n){
  const f=Math.min(89,Math.max(0,Math.floor(n)))
  tip.hidden=false
  tip.style.left=Math.max(86,Math.min(scrub.clientWidth-86,n*scrub.clientWidth/90))+'px'
  id('sample').style.backgroundPosition=(f%10/9*100)+'% '+(Math.floor(f/10)/8*100)+'%'
  tip.querySelector('span').textContent=Math.floor(f/60)+':'+String(f%60).padStart(2,'0')+'   '+parts.filter(([t])=>t<=n).at(-1)[1]
 }
 scrub.addEventListener('pointermove',e=>preview((e.clientX-scrub.getBoundingClientRect().left)/scrub.clientWidth*90))
 scrub.addEventListener('input',()=>preview(+scrub.value))
 for(const ev of ['blur','pointerleave','pointercancel','change'])scrub.addEventListener(ev,()=>tip.hidden=true)
 const clip=id('clip'),control=id('clipControl')
 let mode=5
 function closeClip(){
  clip.pause();clip.hidden=true;control.textContent='▶ Watch clip'
  control.setAttribute('aria-pressed','false')
 }
 control.onclick=async()=>{
  if(!clip.hidden)return closeClip()
  film.pause()
  clip.hidden=false
  const i=mode
  if(clip.dataset.mode!==String(i)){clip.dataset.mode=i;clip.src='img/scene'+i+'.mp4?cut=7'}
  clip.currentTime=0;clip.muted=true
  control.textContent='■ Stop';control.setAttribute('aria-pressed','true')
  try{await clip.play()}catch(e){if(e.name!=='AbortError'&&mode===i)closeClip()}
 }
 document.addEventListener('modeselected',e=>{closeClip();mode=e.detail})
 clip.onended=closeClip;film.addEventListener('play',closeClip)
 document.addEventListener('visibilitychange',()=>{if(document.hidden)closeClip()})
 // Reuse the same map photo, weather controls and event handlers in the enlarged view.
 const wide=id('wideMap'),stage=document.querySelector('.mapstage'),gallery=stage.parentElement
 const expand=id('expandPhoto'),thumbs=id('thumbs')
 const zoom=document.createElement('button'),photo=id('scenery'),space=document.createElement('div')
 zoom.type='button';zoom.id='magnify';zoom.setAttribute('aria-label','Zoom map photo')
 const bounds=()=>photo.parentElement.getBoundingClientRect()
 let magni=false,drag
 function magnify(on,x=.5,y=.5){
  magni=on;zoom.textContent=on?'−':'+'
  zoom.setAttribute('aria-pressed',on)
  photo.parentElement.classList.toggle('magnified',on)
  photo.style.transformOrigin=(x*100)+'% '+(y*100)+'%'
 }
 zoom.onclick=()=>magnify(!magni)
 photo.after(zoom);magnify(false)
 photo.addEventListener('pointerdown',e=>{
  if(!wide.open||!magni)return
  const box=bounds(),[x,y]=photo.style.transformOrigin.split(' ').map(parseFloat)
  drag=[e.clientX,e.clientY,x/100,y/100,box.width,box.height]
  photo.setPointerCapture(e.pointerId)
 })
 photo.addEventListener('lostpointercapture',()=>drag=null)
 photo.addEventListener('pointermove',e=>{
  if(!magni||!drag)return
  const [sx,sy,x,y,w,h]=drag,clamp=v=>Math.max(0,Math.min(1,v))
  magnify(true,clamp(x-(e.clientX-sx)/w),clamp(y-(e.clientY-sy)/h))
 })
 let thumbMap=-1
 function showThumbs({map,view,labels}){
  magnify(false)
  if(thumbMap!==map){
   thumbMap=map;thumbs.replaceChildren()
   labels.forEach((name,i)=>{
    const b=document.createElement('button'),im=new Image()
    b.setAttribute('aria-label','View '+name);b.title=name
    im.loading='lazy';im.src='img/map'+map+'-'+i+'.webp';im.alt=''
    b.append(im);b.onclick=()=>document.dispatchEvent(new CustomEvent('mapjump',{detail:i}))
    thumbs.append(b)
   })
  }
  ;[...thumbs.children].forEach((el,i)=>el.setAttribute('aria-pressed',view===i))
  id('roomLabel').textContent=labels[view]
 }
 document.addEventListener('mapchange',e=>showThumbs(e.detail))
 showThumbs({map:2,view:1,labels:views[2]})
 expand.onclick=()=>{
  if(wide.open)return wide.close()
  space.style.height=stage.offsetHeight+'px';stage.before(space)
  photo.loading='eager'
  id('wideBody').append(stage)
  expand.setAttribute('aria-label','Close map photo')
  expand.classList.add('closing');wide.showModal();expand.focus()
 }
 wide.onclose=()=>{
  magnify(false);space.replaceWith(stage);expand.classList.remove('closing')
  expand.setAttribute('aria-label','Expand map photo')
  expand.focus({preventScroll:true})
 }
 for(const box of [wide,id('shelfDialog')])box.addEventListener('click',e=>{if(e.target===box)box.close()})
 stage.addEventListener('keydown',e=>{
  if(['ArrowRight','ArrowLeft'].includes(e.key)){e.preventDefault();id(e.key==='ArrowRight'?'next':'prev').click()}
 })
 const landscape=document.querySelector('.landscape')
 let start
 landscape.addEventListener('touchstart',e=>{start=e.touches.length===1?e.touches[0]:null},{passive:true})
 landscape.addEventListener('touchend',e=>{
  if(!start||magni)return
  const dx=e.changedTouches[0].clientX-start.clientX,dy=e.changedTouches[0].clientY-start.clientY
  if(Math.abs(dx)>48&&Math.abs(dx)>1.7*Math.abs(dy))id(dx<0?'next':'prev').click()
  start=null
 },{passive:true})
 const dialog=id('shelfDialog'),lookup=id('lookup'),grid=id('propGrid'),list=id('propSelect')
 id('shelfOpen').disabled=true
 document.addEventListener('shelfready',({detail:{items,groups}})=>{
  id('shelfOpen').disabled=false
  function results(){
   const query=lookup.value.toLowerCase().trim().split(/\s+/)
   const frag=document.createDocumentFragment()
   items.forEach(([key,name,group],i)=>{
    const hay=(name+' '+groups[group]).toLowerCase()
    if(!query.every(q=>hay.includes(q)))return
    const b=document.createElement('button'),pic=document.createElement('span')
    pic.style.backgroundPosition=(i%13*100/12)+'% '+(Math.floor(i/13)*100/12)+'%'
    b.append(pic,document.createTextNode(name));b.setAttribute('aria-pressed',key===list.value)
    b.onclick=()=>{
     if(![...list.options].some(x=>x.value===key)){id('category').value='-1';id('category').dispatchEvent(new Event('change'))}
     list.value=key;list.dispatchEvent(new Event('change'))
     dialog.close()
     document.querySelector('.turntable').scrollIntoView({block:'center',behavior:motion.matches?'instant':'smooth'})
     id('modelCanvas').focus({preventScroll:true})
    }
    frag.append(b)
   })
   const n=frag.children.length
   id('matches').textContent=n?n+(n===1?' prop':' props'):'No matches. Try “chair” or “toy”.'
   grid.replaceChildren(frag);grid.scrollTop=0
  }
  lookup.oninput=results
  lookup.onkeydown=e=>{if(e.key==='Enter')grid.querySelector('button')?.click()}
  id('shelfOpen').onclick=()=>{lookup.value='';results();dialog.showModal();lookup.focus()}
  dialog.querySelector('.shut').onclick=()=>dialog.close()
 })
 // Restore the reader’s open control groups when the search is cleared.
 const keyBox=id('keyFind'),groups=[...document.querySelectorAll('.keys details')]
 let saved
 keyBox.oninput=()=>{
  let q=keyBox.value.trim().toLowerCase(),count=0
  if(q&&!saved)saved=groups.map(g=>g.open)
  groups.forEach((g,i)=>{
   const all=g.querySelector('summary').textContent.toLowerCase().includes(q)
   let found=0
   g.querySelectorAll('dl>div').forEach(row=>{
    const code=row.querySelector('kbd').textContent.toLowerCase()
    const match=q.length===1 ? code.split(/[^a-z0-9]+/).includes(q) : all||row.textContent.toLowerCase().includes(q)
    row.hidden=!match
    if(match)found++
   })
   g.hidden=!found
   g.open=q?!!found:(saved?.[i]??g.open)
   count+=found
  })
  if(!q)saved=null
  id('keyResults').textContent=q?(count?count+(count===1?' match':' matches'):'No matching controls'):''
 }
})()
