'use strict';
document.documentElement.classList.remove('no-js');
const menu=document.querySelector('.menu-toggle'),nav=document.querySelector('#navigation');
menu.addEventListener('click',()=>{const open=menu.getAttribute('aria-expanded')!=='true';menu.setAttribute('aria-expanded',String(open));nav.classList.toggle('open',open)});
nav.querySelectorAll('a').forEach(a=>a.addEventListener('click',()=>{nav.classList.remove('open');menu.setAttribute('aria-expanded','false')}));
const tabs=[...document.querySelectorAll('[data-example]')];
function selectTab(tab,focus=false){tabs.forEach(t=>{const active=t===tab;t.setAttribute('aria-selected',String(active));t.tabIndex=active?0:-1;document.querySelector('#example-'+t.dataset.example).hidden=!active});if(focus)tab.focus()}
tabs.forEach((tab,i)=>{tab.addEventListener('click',()=>selectTab(tab));tab.addEventListener('keydown',e=>{let n=i;if(e.key==='ArrowRight')n=(i+1)%tabs.length;else if(e.key==='ArrowLeft')n=(i+tabs.length-1)%tabs.length;else if(e.key==='Home')n=0;else if(e.key==='End')n=tabs.length-1;else return;e.preventDefault();selectTab(tabs[n],true)})});
const dialog=document.querySelector('#lightbox'),large=document.querySelector('#lightbox-image'),caption=document.querySelector('#lightbox-caption');
let lastTrigger=null;
document.querySelectorAll('.zoomable').forEach(button=>button.addEventListener('click',()=>{if(!dialog.showModal)return;lastTrigger=button;large.src=button.dataset.image;large.alt=button.querySelector('img').alt;caption.textContent=button.dataset.caption;dialog.showModal()}));
document.querySelector('#lightbox-close').addEventListener('click',()=>dialog.close());
dialog.addEventListener('click',e=>{if(e.target===dialog){const r=dialog.getBoundingClientRect();if(e.clientX<r.left||e.clientX>r.right||e.clientY<r.top||e.clientY>r.bottom)dialog.close()}});
dialog.addEventListener('close',()=>lastTrigger?.focus());
const pages=['assets/presentation.png','assets/presentation-2.png','assets/presentation-3.png','assets/presentation-calculations.png','assets/presentation-5.png','assets/presentation-6.png'];
let page=0;
function showPage(){const image=document.querySelector('#presentation-image'),button=document.querySelector('#presentation-view');image.src=pages[page];image.alt='Actual engineering report, page '+(page+1)+' of '+pages.length;button.dataset.image=pages[page];button.dataset.caption='Engineering report produced with TRAME Math · page '+(page+1)+' / '+pages.length;document.querySelector('#presentation-label').textContent='Example report · '+(page+1)+' / '+pages.length;document.querySelector('#presentation-prev').disabled=page===0;document.querySelector('#presentation-next').disabled=page===pages.length-1}
document.querySelector('#presentation-prev').addEventListener('click',()=>{if(page>0){page--;showPage()}});
document.querySelector('#presentation-next').addEventListener('click',()=>{if(page<pages.length-1){page++;showPage()}});showPage();

// The gallery is independent from the report-page viewer below it.
const showcase=document.querySelector('.showcase');
const featureSlides=[...showcase.querySelectorAll('.showcase-slide')];
const featureChoices=[...showcase.querySelectorAll('.showcase-dots button')];
const featureCopy=[["Readable calculations", "Named functions, physical units, descriptions and numerical substitutions in one report."], ["Matrix engineering analysis", "Finite-element column buckling with discrete lateral restraints and a calculated mode shape."], ["Numerical integration", "Simpson’s rule and its integration area, with the source editor in dark mode."], ["Editable Office reports", "A DOCX report open in LibreOffice beside the original PDF preview."], ["Physical units and checks", "Unit-aware beam equations, numerical substitutions and a serviceability condition."], ["Vectors, matrices and selection", "MATLAB/Octave-style slicing and logical indexing, retaining physical units."], ["Functions and polar curves", "An anonymous function produces a three-lobed polar curve in the document."], ["Tables and parallel calculations", "Inline calculations inside a Markdown table and side-by-side results."], ["Polynomial fitting and roots", "Fit observations, inspect the residual, find roots and compare the fitted curve."]];
const playback=document.querySelector('#showcase-play');
const reducedMotion=matchMedia('(prefers-reduced-motion: reduce)');
let featureIndex=0,playing=!reducedMotion.matches,featureTimer=null;
function scheduleFeature(){
 clearInterval(featureTimer);
 if(playing&&!document.hidden&&!showcase.matches(':hover')&&!showcase.contains(document.activeElement)&&!dialog.open)
  featureTimer=setInterval(()=>showFeature(featureIndex+1,false),6500);
 playback.textContent=playing?'Pause':'Play';
 playback.setAttribute('aria-pressed',String(playing));
 playback.setAttribute('aria-label',playing?'Pause slideshow':'Play slideshow');
}
function showFeature(index,announce=true){
 featureIndex=(index+featureSlides.length)%featureSlides.length;
 featureSlides.forEach((slide,i)=>slide.hidden=i!==featureIndex);
 featureChoices.forEach((button,i)=>button.setAttribute('aria-current',String(i===featureIndex)));
 document.querySelector('#showcase-title').textContent=featureCopy[featureIndex][0];
 document.querySelector('#showcase-description').textContent=featureCopy[featureIndex][1];
 if(announce)document.querySelector('#showcase-status').textContent='Image '+(featureIndex+1)+' of '+featureSlides.length+': '+featureCopy[featureIndex][0];
 scheduleFeature();
}
featureChoices.forEach((button,i)=>button.addEventListener('click',()=>showFeature(i)));
document.querySelector('#showcase-prev').addEventListener('click',()=>showFeature(featureIndex-1));
document.querySelector('#showcase-next').addEventListener('click',()=>showFeature(featureIndex+1));
playback.addEventListener('click',()=>{playing=!playing;scheduleFeature()});
showcase.addEventListener('keydown',e=>{
 if(!['ArrowLeft','ArrowRight','Home','End'].includes(e.key))return;
 e.preventDefault();showFeature(e.key==='Home'?0:e.key==='End'?featureSlides.length-1:featureIndex+(e.key==='ArrowRight'?1:-1));
 // Preserve keyboard focus when the image being enlarged changes.
 if(e.target.closest('.showcase-slide'))featureSlides[featureIndex].querySelector('button').focus();
});
for(const event of ['mouseenter','mouseleave','focusin'])showcase.addEventListener(event,scheduleFeature);
showcase.addEventListener('focusout',()=>setTimeout(scheduleFeature,0));
document.addEventListener('visibilitychange',scheduleFeature);
dialog.addEventListener('close',scheduleFeature);
dialog.addEventListener('click',scheduleFeature);
showcase.querySelectorAll('.zoomable').forEach(button=>button.addEventListener('click',scheduleFeature));
reducedMotion.addEventListener('change',()=>{if(reducedMotion.matches)playing=false;scheduleFeature()});
showFeature(0,false);
