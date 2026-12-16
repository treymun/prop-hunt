(()=>{
 const el=k=>document.getElementById(k)
 const sites=[
  ['manor','Hollow Fen, 1931','The last night of the Blackhollow line','The Belltower Ritual','Search the manor for three handbells. Get the power back on in the cellar and listen for footsteps on the stairs.','the manor',1,'Butler','Digger','Mourner','Crypt Crawler','Gravekeeper'],
  ['metro','Lower Halvard, 1979','The last train never left','Restart the Reactor','Search the platforms for three fuses and throw both track switches. The pack is closing in on the turbine hall.','the station',0,'Commuter','Trackman','Engineer','Spark-Runner','Hazmat Juggernaut'],
  ['harbor','Port Halvard, 1958','The fog came in and never left','Signal the Boat','Find three prisms to light the lighthouse. Make it back to the tug and hold the radio until help arrives.','the pier',1,'Cannery Worker','Fisher','Barker','Wretch','Deep-Sea Diver']
 ]
 const film=el('film'),roster=el('faces'),portrait=el('beast')
 const track=new Audio(),bars=el('trackBar'),keys=[...el('tracks').children]
 track.volume=.65
 let station=0,playing=-1
 function state(key){
  playing=key
  keys.forEach((b,j)=>{
   b.setAttribute('aria-pressed',j===key)
   b.textContent=(j===key?'■  Stop ': '▶  ')+(j===0?'Radio log':'Boss theme')
  })
  bars.hidden=key<0;bars.firstElementChild.style.transform='scaleX(0)'
 }
 function quiet(){track.pause();state(-1);el('errorAudio').textContent=''}
 function failed(){quiet();el('errorAudio').textContent='Audio is unavailable.'}
 track.onended=quiet
 track.onerror=failed
 track.ontimeupdate=()=>{if(track.duration)bars.firstElementChild.style.transform='scaleX('+track.currentTime/track.duration+')'}
 document.addEventListener('visibilitychange',()=>{if(document.hidden)quiet()})
 for(const id of ['taste','clipControl','enterRoom','ambience','start'])el(id).addEventListener('click',quiet)
 film.addEventListener('play',quiet)
 keys.forEach((b,i)=>b.onclick=()=>{
  const was=playing
  quiet()
  if(was===i)return
  film.pause()
  if(!el('clip').hidden)el('clipControl').click()
  if(el('ambience').getAttribute('aria-pressed')==='true')el('ambience').click()
  document.dispatchEvent(new Event('nightaudio'))
  track.src=(i?'theme':'radio')+'-'+sites[station][0]+'.mp3'
  state(i)
  track.play().catch(e=>{if(e.name!=='AbortError')failed()})
 })
 function group(id,change){
  const items=[...el(id).children]
  function choose(i,...args){
   items.forEach((b,j)=>b.setAttribute('aria-pressed',i===j))
   change(i,...args)
  }
  items.forEach((b,i)=>{
   b.onclick=()=>{if(b.getAttribute('aria-pressed')!=='true')choose(i)}
   b.onkeydown=e=>{
    const to={ArrowRight:i+1,ArrowLeft:i-1,Home:0,End:items.length-1}[e.key]
    if(to===undefined)return
    e.preventDefault()
    const target=items[(items.length+to)%items.length]
    target.focus();target.click()
   }
  })
  return choose
 }
 const face=group('faces',i=>{
  const name=sites[station][7+i]
  portrait.src='img/undead'+(station*5+i)+'.webp'
  portrait.alt=name
  el('rank').textContent=i===4?'Map boss':i===3?'Frenzy wave':'The horde'
  el('beastName').textContent=name
  if(!matchMedia('(prefers-reduced-motion: reduce)').matches)portrait.animate([{opacity:.5,translate:'0 8px'},{opacity:1,translate:'0 0'}],{duration:230,easing:'ease-out'})
 })
 const stage=group('locations',i=>{
  quiet();station=i
  const [key,setting,title,quest,goal,place,v,...names]=sites[i]
  el('night').dataset.area=key
  el('backdrop').src='img/map'+(6+i)+'-'+v+'.webp'
  el('setting').textContent=setting
  el('hook').textContent=title
  el('quest').textContent=quest
  el('goal').textContent=goal
  el('visit').textContent='Explore '+place+' ↓'
  ;[...roster.children].forEach((b,j)=>{
   b.setAttribute('aria-label',names[j]);b.title=names[j]
   b.firstChild.src='img/undead'+(5*i+j)+'.webp'
  })
  face(4)
 })
 stage(0)
 const groups=[[0,1,2,3,4,5],[6,7,8],[9,10,11,12],[11,12],[9,10,11,12],[9,10]]
 const library=group('mapModes',(i,selected)=>{
  const list=groups[i]
  places.forEach((b,m)=>b.hidden=!list.includes(m))
  el('places').style.setProperty('--count',list.length)
  showMap(selected??(list.includes(map)?map:list[0]),0)
 })
 el('visit').onclick=()=>{library(1,6+station)}
 el('seeNight').onclick=()=>{
  el('trailer').scrollIntoView({block:'center',behavior:'instant'})
  el('sound').click()
  if(film.readyState)film.currentTime=55.7143
  else film.addEventListener('loadedmetadata',()=>{film.currentTime=55.7143},{once:true})
 }
})()
