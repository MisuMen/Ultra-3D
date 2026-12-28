//draw_text(0,0,string(cam.width));
draw_surface_ext(cam.normalmap,0,0,.25,.25,0,-1,1);
draw_surface_ext(cam.depthmap,cam.width*.25,0,.25,.25,0,-1,1);
draw_surface_ext(cam.positionmap,cam.width*.5,0,.25,.25,0,-1,1);
draw_surface_ext(cam.lightmap,cam.width*.75,0,.25,.25,0,-1,1);

draw_surface_ext(cam.lightmap,0,0,1,1,0,-1,1);