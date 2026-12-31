'use strict'
const pick=id=>document.getElementById(id)
const video=pick('film')
const reels=window.firstLight
const review=window.review
if(review.stereo){
  const eyes=pick('eyes')
  eyes.hidden=false
  video.muted=true
  video.dataset.eye='pair'
  for(const button of eyes.children){
    button.addEventListener('click',()=>{
      video.dataset.eye=button.dataset.eye
      for(const option of eyes.children) option.setAttribute('aria-pressed',String(option===button))
    })
  }
}
const asset=path=>location.protocol==='file:'?path:path+'?v='+review.version
pick('rotation').hidden=!review.shuffle
pick('rotation').href=asset('shuffle.mp4')
pick('spread').href=asset('all-specials.jpg')
pick('context').textContent=review.context
pick('spread').hidden=!review.spread
pick('offline').hidden=!review.archive || location.protocol==='file:'
function remember(hash){
  // Extracted galleries may have an opaque file origin.
  try{history.replaceState(null,'',hash)}catch{}
}
const pad=n=>String(n).padStart(2,'0')
const clock=t=>Math.floor(t/60)+':'+pad(Math.floor(t%60))
const prefix=reel=>'Reel '+reel.id+' of '+pad(reels.length)
const links=[]
const allItems=reels.flatMap(r=>r.tracks)
const unit=review.specials?'Special':'chapter'
pick('total').textContent=allItems.length+' '+unit+(allItems.length===1?'':'s')
pick('find').placeholder='Find a '+unit
pick('runOn').hidden=reels.length<2
let reelIndex=-1, chapter=-1, pendingTime=0

function make(tag,cls,content){
  const el=document.createElement(tag)
  if(cls) el.className=cls
  if(content!=null) el.textContent=content
  return el
}
function still(item,loading='lazy',suffix=''){
  const image=make('img')
  image.alt=''
  image.loading=loading
  image.width=480
  image.height=300
  image.src=asset(item.id+suffix+'.jpg')
  return image
}
function spot(n){
  if(n===chapter || n<0 || reelIndex<0) return
  chapter=n
  const r=reels[reelIndex]
  const item=r.tracks[chapter]
  for(const [idx,b] of [...pick('chapters').children].entries()){
    b.setAttribute('aria-current',idx===chapter?'true':'false')
  }
  pick('piece').textContent=item.name
  pick('cue').textContent=item.cue
  const jump=pick('jump')
  jump.hidden=!Number.isInteger(item.accent)
  if(!jump.hidden){
    const when=clock(item.accent)
    jump.textContent='Play from '+when
    jump.setAttribute('aria-label','Play from '+when+', just before a strong musical accent in '+item.name)
  }
  setPair(item)
  document.title=item.name+' · First Light · Psykadelia'
}
function advance(){
  if(reelIndex<0 || !video.readyState || pendingTime>0) return
  const r=reels[reelIndex]
  const n=r.tracks.filter(x=>x.start<=video.currentTime+0.001).length-1
  if(n!==chapter && !['#now','#catalog'].includes(location.hash)) remember('#'+r.tracks[n].id)
  spot(n)
}
function notify(text=''){
  pick('notice').textContent=text
  pick('notice').hidden=!text
}
function seek(n,play=false,stamp=null){
  const r=reels[reelIndex]
  pendingTime=stamp??r.tracks[n].start
  video.poster=asset(r.tracks[n].id+'.jpg')
  if(video.readyState){
    video.currentTime=pendingTime
    pendingTime=0
  }
  spot(n)
  remember('#'+r.tracks[n].id)
  if(play){
    notify()
    video.play().catch(error=>{
      if(error.name!=='AbortError') notify('Press play in the video to start this chapter.')
    })
  }
}
function show(i,n=0,focus=false,play=false){
  const r=reels[i]
  if(!r || !r.tracks[n]) return
  if(i!==reelIndex){
    video.pause()
    notify()
    reelIndex=i
    chapter=-1
    pendingTime=r.tracks[n].start
    pick('title').textContent=r.title
    pick('label').textContent=prefix(r)
    pick('runtime').textContent=clock(r.duration)
    pick('sound').textContent=r.song
    pick('previous').disabled=i===0
    pick('next').disabled=i===reels.length-1
    pick('continuous').disabled=i===reels.length-1
    const save=pick('download')
    save.href=asset(r.id+'.mp4')
    save.download='Psykadelia • '+r.id+' '+r.title+'.mp4'
    save.setAttribute('aria-label','Save '+r.title+' as MP4')
    video.setAttribute('aria-label',r.title+' set to '+r.song)
    video.poster=asset(r.tracks[n].id+'.jpg')
    pick('names').src='data:text/vtt;charset=utf-8,'+encodeURIComponent(r.captions)
    video.src=asset(r.id+'.mp4')
    video.load()
    const buttons=r.tracks.map((item,x)=>{
      const btn=make('button','chapter')
      btn.type='button'
      const preview=make('span','still')
      preview.append(still(item,'eager'))
      const name=make('span','name',item.name)
      const time=make('span','time',clock(item.start))
      const row=make('span','row')
      row.append(name,time)
      const line=make('span','line')
      line.append(row,make('span','subject',item.subject))
      btn.append(preview,line)
      btn.setAttribute('aria-label','Play '+item.name+' at '+clock(item.start)+'. '+item.subject+'.')
      btn.addEventListener('click',()=>{
        seek(x,true)
        if(video.getBoundingClientRect().top<0) video.scrollIntoView({block:'start'})
      })
      return btn
    })
    pick('chapters').replaceChildren(...buttons)
    links.forEach((button,j)=>{
      button.setAttribute('aria-current',j===i?'true':'false')
      button.querySelector('.tag').textContent=j===i?'Selected · '+r.id:reels[j].id
    })
  }
  seek(n,play)
  if(focus){
    pick('now').focus({preventScroll:true})
    pick('now').scrollIntoView({block:'start'})
  }
}
function readHash(){
  const name=location.hash.slice(1).toLowerCase()
  if(name.length>0){
    for(let i=0;i<reels.length;i++){
      const n=reels[i].tracks.findIndex(x=>x.id.toLowerCase()===name)
      if(n>=0){show(i,n,reelIndex>=0); return}
    }
  }
  if(reelIndex<0){
    const requested=location.hash
    show(0)
    if(['#now','#catalog'].includes(requested)) remember(requested)
  }
}

const search=pick('find')
function matching(){
  const terms=search.value.toLocaleLowerCase().trim().split(/\s+/).filter(Boolean)
  let count=0
  links.forEach((button,i)=>{
    const r=reels[i]
    const items=r.tracks.map(x=>[x.name,x.subject,x.cue].join(' ').toLocaleLowerCase())
    const title=(r.title+' '+r.song).toLocaleLowerCase()
    const results=items.map(s=>terms.every(term=>s.includes(term)||title.includes(term)))
    const exact=r.tracks.findIndex(x=>x.name.toLocaleLowerCase()===terms.join(' '))
    const at=exact<0?results.indexOf(true):exact
    button.hidden=at===-1
    if(!button.hidden) count++
    button.dataset.start=String(Math.max(0,at))
    button.querySelectorAll('.trackname').forEach((x,j)=>{
      x.classList.toggle('highlight',terms.length>0 && results[j])
    })
  })
  pick('empty').hidden=count>0
}
function gallery(){
  reels.forEach((r,i)=>{
    const card=make('article','reel')
    card.setAttribute('aria-label',r.title)
    const grid=make('div','frame')
    grid.dataset.count=String(r.tracks.length)
    const label=make('span','tag',r.id)
    const row=make('button','row')
    row.type='button'
    const list=make('div','lineup')
    r.tracks.forEach((x,j)=>{
      const thumb=make('button','thumb')
      thumb.type='button'
      thumb.setAttribute('aria-label','Open '+x.name+' in '+r.title)
      thumb.append(still(x),still(x,'lazy','-end'),make('span','badge',x.name))
      thumb.addEventListener('click',()=>show(i,j,true,false))
      grid.append(thumb)
      if(j) list.append(' · ')
      const name=make('button','trackname',x.name)
      name.tabIndex=-1
      name.type='button'
      name.addEventListener('click',()=>show(i,j,true,false))
      list.append(name)
    })
    row.append(make('strong','',r.title),make('span','time',clock(r.duration)))
    row.addEventListener('click',()=>show(i,Number(card.dataset.start||0),true,false))
    card.append(grid,label,row,list)
    pick('reels').append(card)
    links.push(card)
  })
}
const listen=pick('listen'), reveal=pick('reveal')
const trials={
  'direction':['Melody','The voice slides down','The voice slides up'],
  'vowel':['Vowel','A sustained vowel','The vowel opens'],
  'vibrato':['Vibrato','A steady voice','The same voice with vibrato'],
  'bass-slide':['Bass slide','44 Hz down to 35 Hz','44 Hz up to 65 Hz'],
  'cymbal-pitch':['High notes','A 6,581 Hz pulse','An 8,934 Hz pulse'],
  'kick':['Drum hit','A held bass note','A kick joins the bass'],
  'pan':['Stereo','A note on the left','The note on the right'],
  'polarity':['Phase','Both channels in phase','Right channel inverted']
}
let solo=null, sceneAt=0
const clip=pick('clip'), sampleOpt=pick('sampleOpt'), warning=pick('sampleNotice')
sampleOpt.checked=false
sampleOpt.parentElement.hidden=!review.samples
let attempt=0
function silence(){
  ++attempt
  clip.pause()
  warning.hidden=true
}
function compareSide(letter){
  silence()
  align(letter==='a'?100:0)
  if(!review.samples || !sampleOpt.checked || !listen.open || listen.hidden || !solo?.takes?.[sceneAt]) return
  video.pause()
  const token=attempt
  clip.src='listen-'+solo.takes[sceneAt].test+'-'+letter+'.wav'
  clip.play().catch(()=>{
    if(token!==attempt) return
    warning.textContent='Sound could not play. You can still compare the two frames.'
    warning.hidden=false
  })
}
sampleOpt.addEventListener('change',silence)
window.addEventListener('pagehide',silence)

function align(percent){
  const v=Math.max(0,Math.min(100,percent))
  reveal.value=String(v)
  const view=pick('frames')
  view.style.setProperty('--reveal',v+'%')
  view.classList.toggle('whole',v===0 || v===100)
  view.classList.toggle('hide-left',v<17)
  view.classList.toggle('hide-right',v>83)
  pick('hearA').setAttribute('aria-pressed',v===100?'true':'false')
  pick('hearB').setAttribute('aria-pressed',v===0?'true':'false')
  reveal.setAttribute('aria-valuetext',v+'% A, '+(100-v)+'% B')
}
function atMoment(i){
  silence()
  const exam=solo.takes[i]
  sceneAt=i
  const [sound,a,b]=trials[exam.test]
  for(const [j,btn] of [...pick('moments').children].entries()){
    btn.setAttribute('aria-pressed',j===i?'true':'false')
  }
  for(const [letter,label] of [['A',a],['B',b]]){
    pick('sample'+letter).textContent=label
    const img=pick('pair'+letter)
    img.alt=solo.name+' at '+exam.age+' seconds. '+label+'.'
    img.src=exam.key+'-'+letter.toLowerCase()+'.webp'
  }
  pick('frames').setAttribute('aria-label',sound+' in '+solo.name)
  align(50)
}
function setPair(item){
  silence()
  solo=item
  sceneAt=0
  listen.hidden=!item.takes?.length
  if(listen.hidden){listen.open=false;return}
  pick('listenTitle').textContent='See how '+item.name+' responds to sound'
  pick('moments').replaceChildren(...item.takes.map((take,i)=>{
    const btn=make('button','moment',take.age+'s · '+trials[take.test][0])
    btn.type='button'
    btn.addEventListener('click',()=>atMoment(i))
    return btn
  }))
  if(listen.open) atMoment(0)
}
listen.addEventListener('toggle',()=>{
  if(listen.open && !listen.hidden){
    video.pause()
    atMoment(sceneAt)
  }else silence()
})
pick('hearA').addEventListener('click',()=>compareSide('a'))
pick('hearB').addEventListener('click',()=>compareSide('b'))
pick('split').addEventListener('click',()=>{silence();align(50)})
reveal.addEventListener('input',()=>{silence();align(Number(reveal.value))})

video.addEventListener('loadedmetadata',()=>{
  if(pendingTime) video.currentTime=pendingTime
  pendingTime=0
  advance()
})
video.addEventListener('timeupdate',advance)
video.addEventListener('seeked',advance)
video.addEventListener('ended',()=>{
  if(pick('continuous').checked && reelIndex+1<reels.length) show(reelIndex+1,0,false,true)
})
video.addEventListener('playing',()=>{silence();notify();listen.open=false})
video.addEventListener('error',()=>notify('The movie could not load. Use Save MP4 to open it in your player.'))
search.addEventListener('input',matching)
search.addEventListener('keydown',ev=>{
  if(ev.key==='Enter'){
    ev.preventDefault()
    const term=search.value.trim().toLocaleLowerCase()
    const exact=reels.findIndex(r=>r.tracks.some(x=>x.name.toLocaleLowerCase()===term))
    const match=exact<0?links.find(a=>!a.hidden):links[exact]
    match?.querySelector('.row').click()
  }
})
pick('next').addEventListener('click',()=>show(reelIndex+1))
pick('previous').addEventListener('click',()=>show(reelIndex-1))
pick('jump').addEventListener('click',()=>{
  const stamp=reels[reelIndex]?.tracks[chapter]?.accent
  if(!Number.isInteger(stamp)) return
  silence()
  listen.open=false
  seek(chapter,true,stamp)
  if(video.getBoundingClientRect().top<0) video.scrollIntoView({block:'start'})
})
window.addEventListener('hashchange',readHash)
gallery()
matching()
readHash()
