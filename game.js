const film=document.querySelector('video')
const deck=document.querySelector('.deck')
const sound=document.querySelector('#sound')
const play=document.querySelector('#play')
const cc=document.querySelector('#cc')
const motion=matchMedia('(prefers-reduced-motion: reduce)')
const downloads=document.querySelectorAll('.download')
const download=document.querySelector('.pitch .download')
const scrub=document.querySelector('#scrub')
scrub.addEventListener('input',()=>{if(film.readyState>0)film.currentTime=+scrub.value})
film.controls=false
deck.hidden=false
const elapsed=document.getElementById('elapsed')
const progress=document.querySelector('.progress')
film.addEventListener('timeupdate',()=>{
 scrub.value=film.currentTime
 elapsed.textContent=(film.currentTime>=60?'01:':'00:')+String(Math.floor(film.currentTime)%60).padStart(2,'0')
 progress.style.transform='scaleX('+(film.duration?film.currentTime/film.duration:0)+')'
})
const update=()=>{
 play.textContent=film.paused?'▶':'❚❚'
 play.setAttribute('aria-label',film.paused?'Play muted trailer':'Pause trailer')
}
function start(){
 return film.play().catch(()=>{update()})
}
film.addEventListener('play',update)
film.addEventListener('pause',update)
play.addEventListener('click',()=>film.paused?start():film.pause())
cc.addEventListener('click',()=>{
 const track=film.textTracks[0]
 track.mode=track.mode==='showing'?'disabled':'showing'
 cc.setAttribute('aria-pressed',String(track.mode==='showing'))
})
sound.addEventListener('click',async()=>{
 film.currentTime=0
 film.loop=false
 film.muted=false
 film.controls=true
 deck.hidden=true
 film.parentElement.classList.add('listening')
 film.focus({preventScroll:true})
 await start()
})
motion.addEventListener('change',()=>{
 if(motion.matches&&!film.controls&&film.muted){film.pause();film.load()}
})
const finishPanel=document.querySelector('#finish')
const replay=document.querySelector('#replay')
const fullscreen=document.querySelector('#full')
if(!film.requestFullscreen&&!film.webkitEnterFullscreen)fullscreen.hidden=true
fullscreen.addEventListener('click',async()=>{
 try{
  if(!film.requestFullscreen){film.webkitEnterFullscreen();return}
  await film.requestFullscreen()
  film.controls=true
 }catch{
  film.controls=true
  fullscreen.hidden=true
 }
})
document.addEventListener('fullscreenchange',()=>{
 if(!document.fullscreenElement&&!deck.hidden)film.controls=false
})
film.addEventListener('ended',()=>{
 if(film.loop)return
 const wasFocused=document.activeElement===film
 finishPanel.hidden=false
 film.tabIndex=-1
 if(wasFocused)replay.focus({preventScroll:true})
})
replay.onclick=()=>{
 finishPanel.hidden=true
 film.removeAttribute('tabindex')
 film.currentTime=0
 film.focus({preventScroll:true})
 start()
}
film.addEventListener('playing',()=>{finishPanel.hidden=true;film.removeAttribute('tabindex')})
if(!motion.matches)start()
film.addEventListener('click',()=>{
 if(!film.controls)play.click()
})
film.addEventListener('error',()=>{
 film.controls=true
 deck.hidden=true
 const link=document.createElement('a')
 link.href=film.querySelector('source').getAttribute('src')
 link.textContent='Open the trailer separately'
 film.after(link)
})
async function checkRelease(){
 try{
 const response=await fetch('https://api.github.com/repos/treymun/prop-hunt/releases/latest',{credentials:'omit',referrerPolicy:'no-referrer'})
 if(response.status===404)throw Error('release unavailable')
 if(!response.ok)throw Error('retry')
 const release=await response.json()
 if(!release.html_url?.startsWith(download.href+'/releases/tag/'))throw Error('retry')
 const asset=release.assets?.find(x=>x.name==='PropHunt.exe'&&x.state==='uploaded'&&x.size>0&&x.browser_download_url?.startsWith(download.href+'/releases/download/'))
 for(const link of downloads){link.href=asset?.browser_download_url||release.html_url;link.querySelector('span').textContent='Download for Windows'}
 document.querySelector('#notes').href=release.html_url
 document.querySelector('#version').textContent=[release.tag_name,asset&&(asset.size>=1e9?(asset.size/1e9).toFixed(2)+' GB':Math.round(asset.size/1e6)+' MB'),asset?'Windows .exe':'Windows'].filter(Boolean).join('  ·  ')
 if(asset){
 const packs=release.assets.filter(item=>/^PropHunt_[a-z0-9_-]+[.]pck$/i.test(item.name)&&item.state==='uploaded'&&item.size>0)
 const help=document.querySelector('#getExe')
 help.textContent='Save PropHunt.exe in its own folder and open it on your Windows PC.'
 if(packs.length){
  help.textContent+=' Keep your connection on for the first launch. The game downloads '+packs.length+' data packs automatically.'
  const total=asset.size+packs.reduce((sum,item)=>sum+item.size,0)
  document.querySelector('#version').textContent=release.tag_name+'  ·  '+(asset.size>=1e9?(asset.size/1e9).toFixed(2)+' GB':Math.round(asset.size/1e6)+' MB')+' download  ·  '+(total/1e9).toFixed(2)+' GB total'
 }
 }
 }catch(error){
 if(error.message!=='release unavailable'){
  for(const link of downloads){
   link.href='https://github.com/treymun/prop-hunt/releases/latest'
   link.querySelector('span').textContent='Get it on GitHub'
  }
  document.querySelector('#version').textContent='Check GitHub for the latest Windows release'
  return
 }
 document.querySelector('#version').textContent='Check GitHub for availability'
 document.querySelector('#getExe').textContent='When a Windows build is available, open its release page to download PropHunt.exe.'}
}
checkRelease()

// Choose a map and step through the five original map photos.
const places=[...document.querySelectorAll('#places button')]
const scenery=document.querySelector('#scenery')
const views=[["Main hall", "Rec room", "Storage room", "Break room", "Locker room"], ["Reception", "Games room", "Lounge", "Break room", "Wellness room"], ["Patio", "Living room", "Kids' bedroom", "Teen bedroom", "Home cinema"], ["Produce", "Entrance", "Bakery & deli", "Customer service", "Service alley"], ["Playground", "Duck pond", "Park entrance", "Garden beds", "Sports court"], ["Classroom", "Gym", "Cafeteria", "Library", "Entrance lobby"], ["Entry Foyer", "Grand Hall", "Library", "Moonlit Courtyard", "Dining Room"], ["South Platform", "North Platform", "Ticket Concourse", "Turbine Hall", "Signal Control"], ["Midway Arcade", "The Boardwalk", "Wrecked Tugboat", "Pier Gatehouse", "Cannery"], ["Crane Yard", "Container Stacks", "Fuel Pier", "Customs Warehouse", "Pump House Row"], ["Market Courtyard", "Fountain Square", "Cooper's Row", "Rue des Arches", "Town Hall"], ["Helipad", "Penthouse Lounge", "Water Tower Yard", "Sky Garden", "Crane Catwalk"], ["Cedar Yard", "Log Yard", "Covered Bridge", "North Mill", "Mill Creek"]]
let map=2,view=1
function showMap(m,i){
 map=m;view=(i+views[m].length)%views[m].length
 const name=places[m].textContent
 places.forEach((btn,k)=>btn.setAttribute('aria-pressed',String(m===k)))
 scenery.parentElement.getAnimations().forEach(a=>a.cancel());if(!motion.matches)scenery.parentElement.animate([{opacity:.5,transform:'scale(.98)'},{opacity:1,transform:'scale(1)'}],{duration:330})
 scenery.src='img/map'+m+'-'+view+'.webp'
 document.querySelector('#place').textContent=name
 scenery.alt=name+' — '+views[m][view];document.dispatchEvent(new CustomEvent('mapchange',{detail:{map,view,name,labels:views[m]}}))
 document.querySelector('#fraction').textContent=(view+1)+' / '+views[m].length
}
places.forEach((btn,i)=>btn.onclick=()=>showMap(i,map===i?view+1:0))
document.querySelector('#prev').onclick=()=>showMap(map,view-1)
document.querySelector('#next').onclick=()=>showMap(map,view+1)
document.addEventListener('mapjump',e=>showMap(map,e.detail))

// One short tell per round. Answers remain open for keyboard users.
const targets=[...document.querySelectorAll('.targets button')]
const go=document.querySelector('#start'),clue=document.querySelector('#clue')
const roundText=document.querySelector('#round'),scoreText=document.querySelector('#score')
const pool=[[6,'Armchair'],[4,'Rubber duck'],[5,'Teddy bear'],[3,'Garden gnome'],[7,'Toy chest'],[8,'Basketball'],[12,'Plant'],[13,'Box'],[14,'Traffic cone'],[15,'Backpack'],[18,'Guitar'],[19,'Flowers']]
let turn=0,score=0,answer=0,phase='idle',order=[]
const marks=[...document.querySelectorAll('#marks i')]
const random=n=>crypto.getRandomValues(new Uint32Array(1))[0]%n
const change=x=>go.replaceChildren(x)
function ready(){
 clue.textContent='Watch the four props. One will '+(motion.matches?'glow':'twitch')+'. Pick the impostor.'
}
ready()
motion.addEventListener('change',()=>{if(phase==='idle')ready()})
function watch(){
 phase='watch';go.disabled=true;change('Watch closely…')
 clue.textContent='Eyes on the shelf. Look for a quick '+(motion.matches?'glow.':'movement.')
 targets.forEach(btn=>{btn.disabled=true;btn.className=''})
 const speed=740-turn*161
 setTimeout(()=>{
  const target=targets[answer]
  target.style.setProperty('--speed',speed+'ms')
  target.classList.add(motion.matches?'blink':'move')
  setTimeout(()=>{
   target.className=''
   targets.forEach(btn=>btn.disabled=false)
   phase='pick';go.disabled=false;change('Watch again');if(document.activeElement===document.body)go.focus({preventScroll:true})
   clue.textContent=motion.matches?'Which prop lit up?':'Which prop moved?'
  },speed)
 },620+random(450))
}
go.onclick=async()=>{
 if(phase==='watch'||phase==='loading')return
 if(!film.paused)film.pause()
 document.querySelector('.chalk').scrollIntoView({block:'center',behavior:'instant'})
 if(phase==='pick'){watch();return}
 if(turn===3||phase==='idle'){
  turn=score=0;order=pool.slice();marks.forEach(m=>m.className='')
  for(let i=order.length-1;i>0;i--){const j=random(i+1);[order[j],order[i]]=[order[i],order[j]]}
 }
 phase='loading';go.disabled=true
 roundText.textContent='Round '+(turn+1)+' / 3';scoreText.textContent='Score  '+score+' / 3'
 answer=random(4)
 targets.forEach((btn,i)=>{
  const [id,name]=order[4*turn+i]
  btn.className='';btn.disabled=true
  btn.setAttribute('aria-label',(i+1)+'. '+name)
  const img=btn.querySelector('img')
  img.loading='eager';img.src='img/prop'+id+'.webp'
 })
 try {await Promise.all(targets.map(btn=>btn.querySelector('img').decode()))}
 catch{phase='idle';go.disabled=false;change('Try again');clue.textContent='A prop could not load. Try again.';return}
 watch()
}
function pick(i){
 if(phase!=='pick')return
 const correct=i===answer
 marks[turn].className=correct?'hit':'miss'
 if(correct)score++
 const name=order[turn*4+answer][1]
 targets.forEach((btn,n)=>{
  btn.disabled=true
  if(n===answer)btn.className='right'
  else if(n===i)btn.className='wrong'
 })
 turn++;phase='result'
 scoreText.textContent='Score  '+score+' / 3'
 clue.textContent=(correct?'Caught it! ':'Fooled you! ')+'The '+name.toLowerCase()+' was the player.'+(turn===3?(score===3?' Perfect round!':' You got '+score+' out of 3.'):'')
 change(turn===3?'Play again':'Next round →')
 go.focus({preventScroll:true})
}
targets.forEach((btn,i)=>btn.onclick=()=>pick(i))
document.addEventListener('keydown',e=>{
 if(e.target.matches('input,select,textarea')||document.querySelector('dialog[open]')||e.altKey||e.ctrlKey||e.metaKey||e.repeat||phase!=='pick'||!['1','2','3','4'].includes(e.key))return
 const rect=document.querySelector('.targets').getBoundingClientRect()
 if(rect.top>=0&&rect.bottom<=innerHeight)pick(+e.key-1)
})
