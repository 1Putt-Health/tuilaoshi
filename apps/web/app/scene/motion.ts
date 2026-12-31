import depth from "@/images/scene/monkey-depth.webp";
import monkey from "@/images/scene/monkey.webp";
import sun from "@/images/scene/sun.webp";

/** Runs in the page's head, before anything shows. The page starts in 3D unless
    the device asks for less motion, the visitor turned it off here, or there is
    no WebGL; then it is the plain page, which is all there without scripts too.
    In 3D the home page asks for the Monkey King's pictures at once. */
export const motionScript = `(function(){var d=document.documentElement,s=null;
try{s=localStorage.getItem("motion")}catch(e){}
try{if(!document.createElement("canvas").getContext("webgl2"))return}catch(e){return}
d.dataset.can="3d";
if(s!=="on"&&(s==="off"||matchMedia("(prefers-reduced-motion: reduce)").matches))return;
d.dataset.motion="on";
if(location.pathname==="/")${JSON.stringify([monkey.src, depth.src, sun.src])}.forEach(function(h){var l=document.createElement("link");l.rel="preload";l.as="image";l.crossOrigin="anonymous";l.href=h;document.head.appendChild(l)})})()`;
