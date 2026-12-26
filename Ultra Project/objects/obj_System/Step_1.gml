var rotate = keyboard_check(vk_right)-keyboard_check(vk_left);
u3d_camera_rotate(cam,0,0,rotate);
u3d_set_camera(cam);