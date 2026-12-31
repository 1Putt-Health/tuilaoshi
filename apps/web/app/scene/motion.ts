/** Runs in the page's head, before anything shows. The page starts in 3D unless
    the device asks for less motion, the visitor turned it off here, or there is
    no WebGL; then it is the plain page, which is all there without scripts too. */
export const motionScript = `(function(){var d=document.documentElement,s=null;
try{s=localStorage.getItem("motion")}catch(e){}
try{if(!document.createElement("canvas").getContext("webgl2"))return}catch(e){return}
d.dataset.can="3d";
if(s==="on"||(s!=="off"&&!matchMedia("(prefers-reduced-motion: reduce)").matches))d.dataset.motion="on"})()`;
