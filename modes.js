(()=>{
 const get=id=>document.getElementById(id),buttons=[...document.querySelectorAll('.switches button')],hats=[...get('hatRack').children]
 const song=new Audio(),play=get('taste'),drink=get('drink')
 song.volume=.55
 function state(on){
  play.setAttribute('aria-pressed',String(on))
  play.textContent=on?'■ Stop':'▶ Play'
  get('sodaStatus').textContent=''
 }
 function stop(){song.pause();state(false)}
 document.addEventListener('nightaudio',stop)
 get('clipControl').addEventListener('click',stop)
 song.onended=stop
 song.onerror=()=>{stop();get('sodaStatus').textContent='Couldn’t play this jingle.'}
 play.onclick=()=>{
  if(!song.paused)return stop()
  get('film').pause()
  if(get('ambience').getAttribute('aria-pressed')==='true')get('ambience').click()
  song.src='soda-'+drink.value+'.mp3'
  state(true)
  song.play().catch(e=>{if(e.name!=='AbortError')song.onerror()})
 }
 drink.onchange=stop;get('enterRoom').addEventListener('click',stop)
 get('film').addEventListener('play',stop)
 get('ambience').addEventListener('click',stop)
 document.addEventListener('visibilitychange',()=>{if(document.hidden)stop()})
 const animate=el=>{if(!matchMedia('(prefers-reduced-motion: reduce)').matches)el.animate([{transform:'scale(1.045)',opacity:.78},{transform:'scale(1)',opacity:1}],{duration:250,easing:'ease-out'})}
 function engage(list,change){
  list.forEach((btn,i)=>{
   btn.onclick=()=>{
    if(btn.getAttribute('aria-pressed')==='true')return
    list.forEach(b=>b.setAttribute('aria-pressed',String(b===btn)))
    change(btn,i)
   }
   btn.onkeydown=e=>{
    if(!['ArrowLeft','ArrowRight','Home','End'].includes(e.key))return
    e.preventDefault()
    const next=list[e.key==='Home'?0:e.key==='End'?list.length-1:(i+(e.key==='ArrowLeft'?-1:1)+list.length)%list.length]
    next.focus();next.click()
   }
  })
 }
 engage(buttons,(btn,i)=>{
  stop()
  document.dispatchEvent(new CustomEvent('modeselected',{detail:i}))
  const photo=get('modePhoto')
  photo.src='img/mode'+i+'.webp'
  photo.alt=btn.dataset.alt
  get('modeNo').textContent='0'+(i+1)+' / 06'
  get('kind').textContent=btn.dataset.kind
  get('modeName').textContent=btn.lastChild.textContent
  get('brief5').textContent=btn.dataset.summary
  get('soda').hidden=i!==5
  get('together').hidden=i===5
  if(photo.complete)animate(photo);else photo.onload=()=>animate(photo)
 })
 engage(hats,(btn,i)=>{
  const duck=get('outfit')
  duck.src='img/cap'+i+'.webp'
  duck.alt='Rubber duck wearing '+['a cowboy hat','a chef’s hat','a Viking helmet','a crown'][i]
  animate(duck)
 })
})()
