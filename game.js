const film=document.querySelector('video')
const deck=document.querySelector('.deck')
const sound=document.querySelector('#sound')
const play=document.querySelector('#play')
const cc=document.querySelector('#cc')
const motion=matchMedia('(prefers-reduced-motion: reduce)')
const download=document.querySelector('.download')
film.controls=false
deck.hidden=false
const elapsed=document.getElementById('elapsed')
const progress=document.querySelector('.progress')
film.addEventListener('timeupdate',()=>{
 elapsed.textContent='00:'+String(Math.floor(film.currentTime)).padStart(2,'0')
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
 if(!response.ok)return
 const release=await response.json()
 if(!release.html_url?.startsWith(download.href+'/releases/tag/'))return
 download.href=release.html_url
 download.querySelector('span').textContent='Download for Windows'
 }catch{/* The repository link remains available offline or when rate limited. */}
}
checkRelease()
