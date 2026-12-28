cam = new u3d_camera();
u3d_camera_position(cam,x,y,100);
cam.pitch = 35;
cam.length = 300;

u3d_enable(true,cam);

world = new u3d_model();

u3d_model_begin(world);
u3d_model_floor(world,0,0,0,512,512,0,16,16);
u3d_model_block(world,100,100,0,120,120,20,1,1);
u3d_model_end(world);

bulb = new u3d_model();

u3d_model_begin(bulb);
u3d_model_ellipsoid(bulb,0,0,0,4,4,4,1,1,24);
u3d_model_end(bulb);