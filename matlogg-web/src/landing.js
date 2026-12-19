const el=id=>document.getElementById(id)
document.querySelector('.strip').innerHTML=['Norske matvarer','Logg uten nett','Apple Helse'].map((t,i)=>'<div><svg width="30" height="30" viewBox="0 0 24 24" stroke="#cc4826" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" fill="none"><path d="'+['M4 22V3Q8 1 12 3T21 3V15Q17 17 12 15T4 15M10 3V14M4 9Q8 7 12 9T21 9','M2 2l20 20M3 9l3-2M10 5Q16 4 22 9M6 13l4-2M15 11l3 2M9 17q3-2 6 0M12 20h.1','M12 21C-8 9 6-2 12 7C18-2 32 9 12 21M4 12h5l2-3 2 6 2-3h5'][i]+'"/></svg>'+t+'</div>').join('')
const phone=el('hero-phone')
const preview=el('hero-preview')
const pausePreview=el('hero-pause')
const motion=matchMedia('(prefers-reduced-motion: reduce)')
const imagePreviews=document.querySelectorAll('img[data-image-preview]')
function loadImagePreview(image){
  image.src=image.dataset.imagePreview
}
if('IntersectionObserver' in window){
  const imageObserver=new IntersectionObserver(entries=>{
    for(const entry of entries){
      if(!entry.isIntersecting)continue
      loadImagePreview(entry.target)
      imageObserver.unobserve(entry.target)
    }
  },{rootMargin:'220px'})
  imagePreviews.forEach(image=>imageObserver.observe(image))
}else{
  imagePreviews.forEach(loadImagePreview)
}

const desktopMotion=matchMedia('(min-width:801px) and (prefers-reduced-motion:no-preference)')
const heroArt=phone.parentElement
let heroFrame=null

function updateHeroLayers(){
  heroFrame=null
  const distance=Math.min(Math.max(window.scrollY,0),360)
  heroArt.style.setProperty('--phone-offset',distance * .045+'px')
  heroArt.style.setProperty('--bowl-offset',distance * .085+'px')
}
function scheduleHeroLayers(){
  if(heroFrame===null)heroFrame=requestAnimationFrame(updateHeroLayers)
}
function syncHeroLayers(){
  if(desktopMotion.matches){
    window.addEventListener('scroll',scheduleHeroLayers,{passive:true})
    scheduleHeroLayers()
  }else{
    window.removeEventListener('scroll',scheduleHeroLayers)
    if(heroFrame!==null)cancelAnimationFrame(heroFrame)
    heroFrame=null
  }
}
desktopMotion.addEventListener('change',syncHeroLayers)
syncHeroLayers()

if('IntersectionObserver' in window && !motion.matches){
  const revealObserver=new IntersectionObserver(entries=>{
    for(const entry of entries){
      if(!entry.isIntersecting)continue
      entry.target.classList.add('is-revealed')
      revealObserver.unobserve(entry.target)
    }
  })
  document.querySelectorAll('.feature-card, .reuse-screens figure').forEach(item=>revealObserver.observe(item))
}

let previewStarted=false

function showStillImage(){
  if(document.activeElement===pausePreview)el('watch').focus({preventScroll:true})
  phone.classList.remove('has-preview')
  pausePreview.hidden=true
}
function updatePreviewControl(){
  const action=preview.paused?'Fortsett':'Pause'
  pausePreview.firstChild.textContent=action
}
preview.addEventListener('playing',()=>{
  if(motion.matches){preview.pause();return}
  phone.classList.add('has-preview')
  pausePreview.hidden=false
  updatePreviewControl()
})
preview.addEventListener('pause',updatePreviewControl)
preview.addEventListener('ended',showStillImage)
preview.addEventListener('error',showStillImage)
pausePreview.addEventListener('click',()=>{
  if(preview.paused)preview.play().catch(showStillImage)
  else preview.pause()
})
if('IntersectionObserver' in window){
  const observer=new IntersectionObserver(entries=>{
    if(previewStarted||motion.matches||!entries.some(entry=>entry.intersectionRatio>=0.5))return
    previewStarted=true
    observer.disconnect()
    preview.src=preview.dataset.src
    preview.play().catch(showStillImage)
  },{threshold:0.5})
  observer.observe(phone)
  motion.addEventListener('change',()=>{
    if(motion.matches){
      preview.pause()
      showStillImage()
    }else if(!previewStarted){
      observer.unobserve(phone)
      observer.observe(phone)
    }
  })
}
const imageDialog=el('app-image-dialog')
const imageView=el('image-dialog-view')
const largeImage=el('app-image-large')
const zoomOut=el('image-zoom-out')
const zoomIn=el('image-zoom-in')
let imageTrigger
let zoom=1

function setImageZoom(nextZoom){
  zoom=nextZoom
  imageView.style.setProperty('--image-zoom',zoom)
  el('image-zoom-level').textContent=Math.round(zoom*100)+' %'
  zoomOut.disabled=zoom===1
  zoomIn.disabled=zoom===2.5
  if(zoom===1)imageView.scrollTo(0,0)
}
zoomOut.addEventListener('click',()=>setImageZoom(zoom-.5))
zoomIn.addEventListener('click',()=>setImageZoom(zoom+.5))
el('image-close').addEventListener('click',()=>imageDialog.close())
imageDialog.addEventListener('close',()=>imageTrigger?.focus({preventScroll:true}))
imageDialog.addEventListener('click',event=>{
  if(event.target!==imageDialog)return
  const bounds=imageDialog.getBoundingClientRect()
  if(event.clientX<bounds.left||event.clientX>bounds.right||event.clientY<bounds.top||event.clientY>bounds.bottom)imageDialog.close()
})
if(typeof imageDialog.showModal==='function'){
  for(const link of document.querySelectorAll('.feature-image')){
    link.setAttribute('aria-haspopup','dialog')
    link.addEventListener('click',event=>{
      if(event.ctrlKey||event.metaKey||event.shiftKey||event.altKey)return
      event.preventDefault()
      imageTrigger=link
      largeImage.src=link.href
      largeImage.alt=link.querySelector('img').alt
      setImageZoom(1)
      imageDialog.showModal()
    })
  }
}

const modal=el('film'), clip=el('clip')
el('watch').onclick=()=>{
  preview.pause()
  if(!clip.hasAttribute('src'))clip.src=clip.dataset.src
  modal.showModal()
  clip.play().catch(()=>{})
}
el('close').onclick=()=>modal.close()
modal.onclose=()=>clip.pause()
modal.onclick=e=>{if(e.target===modal)modal.close()}
