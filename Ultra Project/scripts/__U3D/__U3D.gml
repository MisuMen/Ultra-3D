global.__u3d_system = {
    mode : 2,
    on : false,
    hidden : true,
    culling : cull_noculling,
    aniso : false,
    object : [],
    model : [],
    texture : [],
    light : [],
    camera : [],
    room : []
}

#macro u3d global.__u3d_system

global.__u3d_mat = matrix_build_identity();

///////////////////////////////////////////////////////////////
#region formats
vertex_format_begin();
vertex_format_add_position_3d();
vertex_format_add_normal();
vertex_format_add_color();
global.__u3d_format_low = vertex_format_end();

vertex_format_begin();
vertex_format_add_position_3d();
vertex_format_add_texcoord();
vertex_format_add_normal();
vertex_format_add_color();
global.__u3d_format_mid = vertex_format_end();

vertex_format_begin();
vertex_format_add_position_3d();
vertex_format_add_texcoord();
vertex_format_add_normal();
vertex_format_add_color();
vertex_format_add_custom(vertex_type_float4,vertex_usage_texcoord);
vertex_format_add_custom(vertex_type_float4,vertex_usage_texcoord);
global.__u3d_format_max = vertex_format_end();


#macro mf_low global.__u3d_format_low
#macro mf_mid global.__u3d_format_mid
#macro mf_max global.__u3d_format_max
#endregion

///////////////////////////////////////////////////////////////
function u3d_enable(enable,camera) {
    u3d.on = enable;
	var c = camera.index;
	gpu_set_texrepeat(true);
    gpu_set_ztestenable(enable ? u3d.hidden : false);
    gpu_set_zwriteenable(enable ? u3d.hidden : false);
    gpu_set_tex_mip_enable(enable ? u3d.aniso : cull_noculling);
    
    if enable {
        gpu_set_cullmode(u3d.culling ? cull_clockwise : cull_noculling);
        gpu_set_tex_mip_filter(u3d.aniso ? tf_anisotropic : tf_point);
        gpu_set_tex_max_mip(u3d.aniso ? 16 : 0);
		
		camera_set_view_mat(c,camera.view);
		camera_set_proj_mat(c,camera.projection);
		camera_apply(c);
		matrix_set(matrix_world,matrix_build_identity());
		
    } else {
        gpu_set_cullmode(cull_noculling);
        gpu_set_tex_mip_filter(tf_point);
        gpu_set_tex_max_mip(0);
		
		var cw = camera_get_view_width(c);
		var ch = camera_get_view_height(c);
		var cx = camera_get_view_x(c);
		var cy = camera_get_view_y(c);
		
		camera_set_view_mat(c,matrix_build_lookat(cx+(cw/2),cy+(ch/2),-1,cx+(cw/2),cy+(ch/2),1,0,1,0));
		camera_set_proj_mat(c,matrix_build_projection_ortho(cw,ch,1,32000));
		camera_apply(c);
		
		matrix_set(matrix_world,matrix_build_identity());
    }
}

function u3d_set_hidden(enable) {
    u3d.hidden = enable;
    gpu_set_ztestenable(u3d.on ? u3d.hidden : false);
    gpu_set_zwriteenable(u3d.on ? u3d.hidden : false);
}

function u3d_set_culling(enable) {
    u3d.culling = enable;
    if u3d.on {
        gpu_set_cullmode(u3d.culling ? cull_clockwise : cull_noculling);
    }
}

function u3d_set_anisotropic(enable) {
    u3d.aniso = enable;
    if u3d.on {
        gpu_set_tex_mip_filter(u3d.aniso ? tf_anisotropic : tf_point);
        gpu_set_tex_max_mip(u3d.aniso ? 16 : 0);
    } else {
        gpu_set_tex_mip_filter(tf_point);
        gpu_set_tex_max_mip(0);
    }
}

////////////////////////////////////////////////////////////////
function u3d_object() constructor {
    x = 0;
    y = 0;
    z = 0;
    w = 0;
    
    hspeed = 0;
    vspeed = 0;
    fspeed = 0;
    
    direction = 0;
    angle = 0;
    
    gravity = 0;
    gravity_x = 0;
    gravity_y = 0;
    gravity_z = 0;
    gravity_w = 0;
    
    model_index = undefined;
    mask = {};
    
    animate = false;
    animation = [];
    frame = 0;
    frame_speed = 0;
    
    array_push(u3d.object,self);
}

////////////////////////////////////////////////////////////////
#region models
function u3d_model() constructor {
    index = vertex_create_buffer();
    xorigin = 0;
    yorigin = 0;
    zorigin = 0;
    color = c_white;
    alpha = 1;
    
    open = undefined;
    
    vmap = ds_map_create();
    
    static start = function() {
        open = true;
        vertex_begin(index,mf_mid);
    }
    
    static vertex = function(x,y,z,u,v,nx,ny,nz) {
        if open == undefined {show_error("You forgot to use start() to initiate model build",true);}
        if open == false {show_error("Model was already built and closed",true);}
        if nx <.001 && nx >-.001 nx = .001;
        if ny <.001 && ny >-.001 ny = .001;
        vertex_position_3d(index,x,y,z);
        vertex_texcoord(index,u,v);
        vertex_normal(index,nx,ny,nz);
        vertex_color(index,draw_get_colour(),draw_get_alpha());
    }
    
    static triangle = function(x1,y1,z1,u1,v1,x2,y2,z2,u2,v2,x3,y3,z3,u3,v3,smooth=true) {
        if open == undefined {show_error("You forgot to use start() to initiate model build",true);}
        if open == false {show_error("Model was already built and closed",true);}
        var nx = ((z2-z1)*(y3-y1))-((y2-y1)*(z3-z1)), ny = ((x2-x1)*(z3-z1))-((z2-z1)*(x3-x1)), nz = ((y2-y1)*(x3-x1))-((x2-x1)*(y3-y1));
        vertex(x1,y1,z1,u1,v1,nx,ny,nz);
        vertex(x2,y2,z2,u2,v2,nx,ny,nz);
        vertex(x3,y3,z3,u3,v3,nx,ny,nz);
        
        //save values for smooth normal calculation
        var key = fstring(x1)+"|"+fstring(y1)+"|"+fstring(z1);
        
        if ds_map_exists(vmap,"P|"+key) {vmap[? "P|"+key] += 1;} else {vmap[? "P|"+key] = 1;}
        if ds_map_exists(vmap,"X|"+key) {vmap[? "X|"+key] +=nx;} else {vmap[? "X|"+key] =nx;}
        if ds_map_exists(vmap,"Y|"+key) {vmap[? "Y|"+key] +=ny;} else {vmap[? "Y|"+key] =ny;}
        if ds_map_exists(vmap,"Z|"+key) {vmap[? "Z|"+key] +=nz;} else {vmap[? "Z|"+key] =nz;}
        
        key = fstring(x2)+"|"+fstring(y2)+"|"+fstring(z2);
        
        if ds_map_exists(vmap,"P|"+key) {vmap[? "P|"+key] += 1;} else {vmap[? "P|"+key] = 1;}
        if ds_map_exists(vmap,"X|"+key) {vmap[? "X|"+key] +=nx;} else {vmap[? "X|"+key] =nx;}
        if ds_map_exists(vmap,"Y|"+key) {vmap[? "Y|"+key] +=ny;} else {vmap[? "Y|"+key] =ny;}
        if ds_map_exists(vmap,"Z|"+key) {vmap[? "Z|"+key] +=nz;} else {vmap[? "Z|"+key] =nz;}
        
        key = fstring(x3)+"|"+fstring(y3)+"|"+fstring(z3);
        
        if ds_map_exists(vmap,"P|"+key) {vmap[? "P|"+key] += 1;} else {vmap[? "P|"+key] = 1;}
        if ds_map_exists(vmap,"X|"+key) {vmap[? "X|"+key] +=nx;} else {vmap[? "X|"+key] =nx;}
        if ds_map_exists(vmap,"Y|"+key) {vmap[? "Y|"+key] +=ny;} else {vmap[? "Y|"+key] =ny;}
        if ds_map_exists(vmap,"Z|"+key) {vmap[? "Z|"+key] +=nz;} else {vmap[? "Z|"+key] =nz;}
    }
    
    static build = function(format) {
        if open == undefined {show_error("You forgot to use start() to initiate model build",true);}
        if open == false {show_error("Model was already built and closed",true);}
        
        //////////////////////////////////
        vertex_end(index);
    
        var new_index = vertex_create_buffer();
        vertex_begin(new_index,format);
        
        var copy = buffer_create_from_vertex_buffer(index,buffer_fixed,1);
        
        buffer_seek(copy,buffer_seek_start,0);
        var count = vertex_get_number(index)/3;
        
        repeat(count) {
            
            var x1 = buffer_read(copy,buffer_f32);
            var y1 = buffer_read(copy,buffer_f32);
            var z1 = buffer_read(copy,buffer_f32);
            var u1 = buffer_read(copy,buffer_f32);
            var v1 = buffer_read(copy,buffer_f32);
            var nx1= buffer_read(copy,buffer_f32);
            var ny1= buffer_read(copy,buffer_f32);
            var nz1= buffer_read(copy,buffer_f32);
            var ca1 = buffer_read(copy,buffer_u8);
			var cb1 = buffer_read(copy,buffer_u8);
			var cc1 = buffer_read(copy,buffer_u8);
			var cd1 = buffer_read(copy,buffer_u8);
            //var r1 = buffer_read(copy,buffer_f32);
            //var m1 = buffer_read(copy,buffer_f32);
            //var g1 = buffer_read(copy,buffer_f32);
            //var s1 = buffer_read(copy,buffer_f32);
			//var ra1 = buffer_read(copy,buffer_f32);
            //var rb1 = buffer_read(copy,buffer_f32);
            //var rc1 = buffer_read(copy,buffer_f32);
            //var rd1 = buffer_read(copy,buffer_f32);
            
            var x2 = buffer_read(copy,buffer_f32);
            var y2 = buffer_read(copy,buffer_f32);
            var z2 = buffer_read(copy,buffer_f32);
            var u2 = buffer_read(copy,buffer_f32);
            var v2 = buffer_read(copy,buffer_f32);
            var nx2= buffer_read(copy,buffer_f32);
            var ny2= buffer_read(copy,buffer_f32);
            var nz2= buffer_read(copy,buffer_f32);
            var ca2 = buffer_read(copy,buffer_u8);
			var cb2 = buffer_read(copy,buffer_u8);
			var cc2 = buffer_read(copy,buffer_u8);
			var cd2 = buffer_read(copy,buffer_u8);
            //var r2 = buffer_read(copy,buffer_f32);
            //var m2 = buffer_read(copy,buffer_f32);
            //var g2 = buffer_read(copy,buffer_f32);
            //var s2 = buffer_read(copy,buffer_f32);
			//var ra2 = buffer_read(copy,buffer_f32);
            //var rb2 = buffer_read(copy,buffer_f32);
            //var rc2 = buffer_read(copy,buffer_f32);
            //var rd2 = buffer_read(copy,buffer_f32);
            
            var x3 = buffer_read(copy,buffer_f32);
            var y3 = buffer_read(copy,buffer_f32);
            var z3 = buffer_read(copy,buffer_f32);
            var u3 = buffer_read(copy,buffer_f32);
            var v3 = buffer_read(copy,buffer_f32);
            var nx3= buffer_read(copy,buffer_f32);
            var ny3= buffer_read(copy,buffer_f32);
            var nz3= buffer_read(copy,buffer_f32);
            var ca3 = buffer_read(copy,buffer_u8);
			var cb3 = buffer_read(copy,buffer_u8);
			var cc3 = buffer_read(copy,buffer_u8);
			var cd3 = buffer_read(copy,buffer_u8);
            //var r3 = buffer_read(copy,buffer_f32);
            //var m3 = buffer_read(copy,buffer_f32);
            //var g3 = buffer_read(copy,buffer_f32);
            //var s3 = buffer_read(copy,buffer_f32);
			//var ra3 = buffer_read(copy,buffer_f32);
            //var rb3 = buffer_read(copy,buffer_f32);
            //var rc3 = buffer_read(copy,buffer_f32);
            //var rd3 = buffer_read(copy,buffer_f32);
            
            ////////////SMOOTH NORMALS/////////////
            var s_nx1=nx1, s_ny1=ny1, s_nz1=nz1, s_nx2=nx2, s_ny2=ny2, s_nz2=nz2, s_nx3=nx3, s_ny3=ny3, s_nz3=nz3;
            
            var m = vmap;
            var key1 = fstring(x1)+"|"+fstring(y1)+"|"+fstring(z1);
            var key2 = fstring(x2)+"|"+fstring(y2)+"|"+fstring(z2);
            var key3 = fstring(x3)+"|"+fstring(y3)+"|"+fstring(z3);
			
			var d1, d2, d3;
            if (!ds_map_exists(m,"P|"+key1)) {d1 = 1;} else {d1 = ds_map_find_value(m,"P|"+key1);}
            if (!ds_map_exists(m,"P|"+key2)) {d2 = 1;} else {d2 = ds_map_find_value(m,"P|"+key2);}
            if (!ds_map_exists(m,"P|"+key3)) {d3 = 1;} else {d3 = ds_map_find_value(m,"P|"+key3);}

            if (ds_map_exists(m,"X|"+key1)) { s_nx1 = m[?"X|"+key1]/d1; s_ny1 = m[?"Y|"+key1]/d1; s_nz1 = m[?"Z|"+key1]/d1; }
            if (ds_map_exists(m,"X|"+key2)) { s_nx2 = m[?"X|"+key2]/d2; s_ny2 = m[?"Y|"+key2]/d2; s_nz2 = m[?"Z|"+key2]/d2; }
            if (ds_map_exists(m,"X|"+key3)) { s_nx3 = m[?"X|"+key3]/d3; s_ny3 = m[?"Y|"+key3]/d3; s_nz3 = m[?"Z|"+key3]/d3; }
            
            ////////////adjust smooth factor/////////////
			var ss = 1;
			nx1 = lerp(nx1,s_nx1,ss); ny1 = lerp(ny1,s_ny1,ss); nz1 = lerp(nz1,s_nz1,ss);
            nx2 = lerp(nx2,s_nx2,ss); ny2 = lerp(ny2,s_ny2,ss); nz2 = lerp(nz2,s_nz2,ss);
            nx3 = lerp(nx3,s_nx3,ss); ny3 = lerp(ny3,s_ny3,ss); nz3 = lerp(nz3,s_nz3,ss);
            //nx1 = lerp(nx1,s_nx1,s1); ny1 = lerp(ny1,s_ny1,s1); nz1 = lerp(nz1,s_nz1,s1);
            //nx2 = lerp(nx2,s_nx2,s2); ny2 = lerp(ny2,s_ny2,s2); nz2 = lerp(nz2,s_nz2,s2);
            //nx3 = lerp(nx3,s_nx3,s3); ny3 = lerp(ny3,s_ny3,s3); nz3 = lerp(nz3,s_nz3,s3);
			
            vertex_position_3d(new_index,x1,y1,z1); vertex_texcoord(new_index,u1,v1); vertex_normal(new_index,nx1,ny1,nz1); vertex_color(new_index,make_color_rgb(ca1,cb1,cc1),cd1/255); //vertex_float4(new_index,r1,m1,g1,0); vertex_float4(new_index,ra1,rb1,rc1,0);
            
            vertex_position_3d(new_index,x2,y2,z2); vertex_texcoord(new_index,u2,v2); vertex_normal(new_index,nx2,ny2,nz2); vertex_color(new_index,make_color_rgb(ca2,cb2,cc2),cd2/255); //vertex_float4(new_index,r2,m2,g2,0); vertex_float4(new_index,ra1,rb1,rc1,0);
            
            vertex_position_3d(new_index,x3,y3,z3); vertex_texcoord(new_index,u3,v3); vertex_normal(new_index,nx3,ny3,nz3); vertex_color(new_index,make_color_rgb(ca3,cb3,cc3),cd3/255); //vertex_float4(new_index,r3,m3,g3,0); vertex_float4(new_index,ra1,rb1,rc1,0);
        }
        vertex_delete_buffer(index);
        vertex_end(new_index);
        vertex_freeze(new_index);
        index = new_index;
        open = false;
        //////////////////////////////////
    }
    
    static fstring = function(str) {
        return string_replace(string_format(str,8,2),"-0","0");
    }
}

function u3d_model_begin(ind) {
    ind.start();
}

function u3d_model_vertex(ind,x,y,z,u,v,nx,ny,nz) {
    ind.vertex(x,y,z,u,v,nx,ny,nz);
}

function u3d_model_quad(ind,x1,y1,z1,x2,y2,z2,x3,y3,z3,x4,y4,z4,u,v) {
    var u1 = 0, v1 = 0, u2 = u, v2 = v;
    ind.triangle(x1,y1,z1,u1,v1,x2,y2,z2,u1,v2,x3,y3,z3,u2,v2,false);
    ind.triangle(x3,y3,z3,u2,v2,x4,y4,z4,u2,v1,x1,y1,z1,u1,v1,false);
}

function u3d_model_end(ind,format=mf_mid) {
    ind.build(format);
}

function u3d_model_draw(ind,x,y,z,texture) {
    if ind.open == undefined {show_error("You have not created any model structure for this index!",true);}
    matrix_set(matrix_world,matrix_build(x,y,z,0,0,0,1,1,1));
    vertex_submit(ind.index,pr_trianglelist,texture);
    matrix_set(matrix_world,matrix_build_identity());
}

function u3d_model_transform(xtrans,ytrans,ztrans,xrot,yrot,zrot,xscale,yscale,zscale) {
	global.__u3d_mat = matrix_build(xtrans,ytrans,ztrans,xrot,yrot,zrot,xscale,yscale,zscale);
}
	
function u3d_model_transform_default() {
	global.__u3d_mat = matrix_build_identity();
}

/////////

function u3d_model_floor(ind,x1,y1,z1,x2,y2,z2,u,v) {
    var u1 = 0, v1 = 0, u2 = u, v2 = v;
	var p1 = matrix_transform_vertex(global.__u3d_mat,x1,y1,z1);
	var p2 = matrix_transform_vertex(global.__u3d_mat,x1,y2,z1);
	var p3 = matrix_transform_vertex(global.__u3d_mat,x2,y2,z1);
	var p4 = matrix_transform_vertex(global.__u3d_mat,x2,y1,z1);
	ind.triangle(p1[0],p1[1],p1[2],u1,v1, p2[0],p2[1],p2[2],u1,v2, p3[0],p3[1],p3[2],u2,v2,false);
	ind.triangle(p3[0],p3[1],p3[2],u2,v2, p4[0],p4[1],p4[2],u2,v1, p1[0],p1[1],p1[2],u1,v1,false);
}

function u3d_model_wall(ind,x1,y1,z1,x2,y2,z2,u,v) {
    var u1 = 0, v1 = 0, u2 = u, v2 = v;
	var p1 = matrix_transform_vertex(global.__u3d_mat,x1,y1,z2);
	var p2 = matrix_transform_vertex(global.__u3d_mat,x1,y1,z1);
	var p3 = matrix_transform_vertex(global.__u3d_mat,x2,y2,z1);
	var p4 = matrix_transform_vertex(global.__u3d_mat,x2,y2,z2);
    ind.triangle(p4[0],p4[1],p4[2],u1,v1, p3[0],p3[1],p3[2],u1,v2, p2[0],p2[1],p2[2],u2,v2); 
    ind.triangle(p2[0],p2[1],p2[2],u2,v2, p1[0],p1[1],p1[2],u2,v1, p4[0],p4[1],p4[2],u1,v1);
}

function u3d_model_block(ind,x1,y1,z1,x2,y2,z2,u,v) {
	u3d_model_wall(ind,x1,y1,z1,x1,y2,z2,u,v);
    u3d_model_wall(ind,x1,y2,z1,x2,y2,z2,u,v);
    u3d_model_wall(ind,x2,y2,z1,x2,y1,z2,u,v);
    u3d_model_wall(ind,x2,y1,z1,x1,y1,z2,u,v);
    u3d_model_floor(ind,x1,y1,z2,x2,y2,z2,u,v);
    u3d_model_floor(ind,x2,y1,z1,x1,y2,z1,u,v);
}

function u3d_model_block_uv(ind1,ind2,ind3,x1,y1,z1,x2,y2,z2,u1,v1,u2,v2,u3,v3) {
    
    u3d_model_wall( ind1,x1,y1,z1,x1,y2,z2,u1,v1);
    u3d_model_wall( ind1,x1,y2,z1,x2,y2,z2,u1,v1);
    u3d_model_wall( ind1,x2,y2,z1,x2,y1,z2,u1,v1);
    u3d_model_wall( ind1,x2,y1,z1,x1,y1,z2,u1,v1);
    u3d_model_floor(ind2,x1,y1,z2,x2,y2,z2,u2,v2);
    u3d_model_floor(ind3,x2,y1,z1,x1,y2,z1,u3,v3);
}

function u3d_model_cone(ind,x1,y1,z1,x2,y2,z2,xradius,yradius,u,v,steps) {
    for(var i = 0; i < 360; i += 360/steps) {
        var _x1 = x1 + (dcos(i)*xradius);
        var _y1 = y1 - (dsin(i)*yradius);
        
        var _x2 = x1 + (dcos(i+(360/steps))*xradius);
        var _y2 = y1 - (dsin(i+(360/steps))*yradius);
		
		var u1 = lerp(0,u,i/360);
		var u2 = lerp(0,u,(i+(360/steps))/360);
        
		var p1 = matrix_transform_vertex(global.__u3d_mat,x2,y2,z2);
		var p2 = matrix_transform_vertex(global.__u3d_mat,_x1,_y1,z1);
		var p3 = matrix_transform_vertex(global.__u3d_mat,_x2,_y2,z1);
		
		ind.triangle(p1[0],p1[1],p1[2],u1,0, p2[0],p2[1],p2[2],u1,v, p3[0],p3[1],p3[2],u2,v);
    }
}

function u3d_model_cylinder(ind,x1,y1,z1,x2,y2,z2,radius1,radius2,u,v,steps) {
	//var ps = global.__D3D_SHADING;
    for(var i = 0; i < 360; i += 360/steps) {
        var _x1 = x2 + (dcos(i)*radius2);
        var _y1 = y2 - (dsin(i)*radius2);
        
        var _x2 = x1 + (dcos(i)*radius1);
        var _y2 = y1 - (dsin(i)*radius1);
        
        var _x3 = x2 + (dcos(i+(360/steps))*radius2);
        var _y3 = y2 - (dsin(i+(360/steps))*radius2);
        
        var _x4 = x1 + (dcos(i+(360/steps))*radius1);
        var _y4 = y1 - (dsin(i+(360/steps))*radius1);
		
		var u1 = lerp(0,u,i/360);
		var u2 = lerp(0,u,(i+(360/steps))/360);
        
		var u3 = .5 + dcos(i) * .5;
		var u4 = .5 + dcos(i+(360/steps)) * .5;
		var v3 = .5 - dsin(i) * .5;
		var v4 = .5 - dsin(i+(360/steps)) * .5;
		
		var p1 = matrix_transform_vertex(global.__u3d_mat,_x1,_y1,z2);
		var p2 = matrix_transform_vertex(global.__u3d_mat,_x2,_y2,z1);
		var p3 = matrix_transform_vertex(global.__u3d_mat,_x4,_y4,z1);
		var p4 = matrix_transform_vertex(global.__u3d_mat,_x3,_y3,z2);
		var p5 = matrix_transform_vertex(global.__u3d_mat,x1,y1,z1);
		var p6 = matrix_transform_vertex(global.__u3d_mat,x2,y2,z2);
		
		ind.triangle(p1[0],p1[1],p1[2],u1,0, p2[0],p2[1],p2[2],u1,v, p3[0],p3[1],p3[2],u2,v);
		ind.triangle(p3[0],p3[1],p3[2],u2,v, p4[0],p4[1],p4[2],u2,0, p1[0],p1[1],p1[2],u1,0);
        
		//global.__D3D_SHADING = false;
		ind.triangle(p1[0],p1[1],p1[2],u3,v3, p4[0],p4[1],p4[2],u4,v4, p6[0],p6[1],p6[2],.5,.5);
        ind.triangle(p2[0],p2[1],p2[2],u3,v3, p5[0],p5[1],p5[2],.5,.5, p3[0],p3[1],p3[2],u4,v4);
		//global.__D3D_SHADING = ps;
    }
}

function u3d_model_ellipsoid(ind,x1,y1,z1,xradius,yradius,zradius,u,v,steps) {
    for(var i = 0; i < 360; i += 360/steps) {
		for(var j = -90; j < 90; j += 180/steps) {
			var _x1 = x1 + (dcos(i)*dcos(j+(180/steps))*xradius);
			var _y1 = y1 - (dsin(i)*dcos(j+(180/steps))*yradius);
			var _z1 = z1 + (dtan(j+(180/steps))*dcos(j+(180/steps))*zradius);
        
			var _x2 = x1 + (dcos(i)*dcos(j)*xradius);
			var _y2 = y1 - (dsin(i)*dcos(j)*yradius);
			var _z2 = z1 + (dtan(j)*dcos(j)*zradius);
        
			var _x3 = x1 + (dcos(i+(360/steps))*dcos(j+(180/steps))*xradius);
			var _y3 = y1 - (dsin(i+(360/steps))*dcos(j+(180/steps))*yradius);
			var _z3 = z1 + (dtan(j+(180/steps))*dcos(j+(180/steps))*zradius);
        
			var _x4 = x1 + (dcos(i+(360/steps))*dcos(j)*xradius);
			var _y4 = y1 - (dsin(i+(360/steps))*dcos(j)*yradius);
			var _z4 = z1 + (dtan(j)*dcos(j)*zradius);
			
			var u1 = lerp(0,u,i/360);
			var u2 = lerp(0,u,(i+(360/steps))/360);
			var v1 = lerp(0,v,(j+90)/180);
			var v2 = lerp(0,v,(j+90+(180/steps))/180);
        
			var p1 = matrix_transform_vertex(global.__u3d_mat,_x1,_y1,_z1);
			var p2 = matrix_transform_vertex(global.__u3d_mat,_x2,_y2,_z2);
			var p3 = matrix_transform_vertex(global.__u3d_mat,_x4,_y4,_z4);
			var p4 = matrix_transform_vertex(global.__u3d_mat,_x3,_y3,_z3);
			
			ind.triangle(p1[0],p1[1],p1[2],u1,v1, p2[0],p2[1],p2[2],u1,v2, p3[0],p3[1],p3[2],u2,v2);
			ind.triangle(p3[0],p3[1],p3[2],u2,v2, p4[0],p4[1],p4[2],u2,v1, p1[0],p1[1],p1[2],u1,v1);
		}
    }
}
#endregion
////////////////////////////////////////////////////////////////
#region textures
function u3d_texture(tex=undefined) constructor {
    index = tex;
    lod = [];
    s = 0;
    t = 0;
    u = 1;
    v = 1;
}

function u3d_texture_sprite(tex,spr,img) {
	tex.index = sprite_get_texture(spr,subimg);
}

function u3d_texture_surface(tex,surf) {
	tex.index = surface_get_texture(surf);
}
#endregion
////////////////////////////////////////////////////////////////
#region camera
function u3d_camera(camera=view_camera[0]) constructor {
    index = camera;
	
	x = 0;
    y = 0;
    z = 9;
    yaw = 0;
	pitch = 0;
	roll = 0;
	xlook = x;
	ylook = y;
	zlook = z;
	
	
	width = camera_get_view_width(camera);
	height = camera_get_view_height(camera);
	length = 1;
	
	fov = 45;
	near = 1;
	far = 32000;
	
	view = matrix_build_lookat(x,y,z,xlook,ylook,zlook,0,0,-1);
	projection = matrix_build_projection_perspective(width/height,1,near,far);
	
	albedo = undefined;
	depthmap = undefined;
	normalmap = undefined;
	positionmap = undefined;
	lightmap = undefined;
	scene = undefined;
	
	static set_view = function(x1,y1,z1,x2,y2,z2) {
		//x = x1; y = y1; z = z1;
		xlook = x2; ylook = y2; zlook = z2;
		view = matrix_build_lookat(x1,y1,z1,xlook,ylook,zlook,0,0,-1);
	}
	
	static set_projection = function(_type,_width,_height,_near,_far,_fov=undefined) {
		
		near = _near;
		far = _far;
		fov = _fov;
		
		switch(_type) {
			case 0: projection = matrix_build_projection_perspective(_width,_height,_near,_far); break;
			case 1: projection = matrix_build_projection_perspective_fov(_fov,_width/_height,_near,_far); break;
			case 2: projection = matrix_build_projection_ortho(_width/_height,1,_near,_far); break;
		}
	}
}

function u3d_set_view(camera,x1,y1,z1,x2,y2,z2) {
	camera.set_view(x1,y1,z1,x2,y2,z2);
}

function u3d_set_projection(camera,type,width,height,near,far,fov=undefined) {
	camera.set_projection(type,width,height,near,far,fov=undefined);
}

function u3d_set_camera(camera,index=view_camera[0]) {
	u3d_set_view(camera,camera.x,camera.y,camera.z,camera.xlook,camera.ylook,camera.zlook);
	u3d_set_projection(camera,0,camera.width/camera.height,1,camera.near,camera.far);
	u3d_camera_update(camera,index);
}

function u3d_camera_update(camera,index=view_camera[0]) {
	camera_set_view_mat(index,camera.view);
	camera_set_proj_mat(index,camera.projection);
	camera_apply(index);
}
	
function u3d_camera_position(camera,x,y,z) {
	camera.xlook = x;
	camera.ylook = y;
	camera.zlook = z;
}

function u3d_camera_rotation(camera,xrot,yrot,zrot) {
	camera.yaw = zrot;
	camera.pitch = yrot;
	camera.roll = xrot;
}

function u3d_camera_pan(camera,hsp,vsp,fsp) {
		camera.xlook += dcos(camera.yaw) * dcos(camera.pitch) * hsp;
		camera.ylook -= dsin(camera.yaw) * dcos(camera.pitch) * vsp;
		camera.zlook += dtan(camera.pitch)*dcos(camera.pitch) * fsp;
}

function u3d_camera_rotate(camera,xrot,yrot,zrot) {
	camera.yaw += zrot;
	camera.pitch += yrot;
	camera.roll += xrot;
	camera.x = camera.xlook + dcos(camera.yaw) * dcos(camera.pitch) * camera.length;
	camera.y = camera.ylook - dsin(camera.yaw) * dcos(camera.pitch) * camera.length;
	camera.z = camera.zlook + dtan(camera.pitch)*dcos(camera.pitch) * camera.length;
}

/////////////
function u3d_camera_set_albedo(camera) {
	if !surface_exists(camera.albedo) camera.albedo = surface_create(camera.width,camera.height);
	surface_set_target(camera.albedo);
	draw_clear_alpha(0,1);
	u3d_camera_update(camera);
	event_user(0);
	event_perform(ev_draw,ev_draw_normal);
	surface_reset_target();
}

function u3d_camera_set_normalmap(camera) {
	if !surface_exists(camera.normalmap) camera.normalmap = surface_create(camera.width,camera.height);
	surface_set_target(camera.normalmap);
	draw_clear_alpha(0,0);
	u3d_camera_update(camera);
	shader_set(shd_prerender);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"vtype"),0.);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"ftype"),1.);
	//event_user(0);
	event_perform(ev_draw,ev_draw_normal);
	shader_reset()
	surface_reset_target();
}

function u3d_camera_set_depthmap(camera) {
	if !surface_exists(camera.depthmap) camera.depthmap = surface_create(camera.width,camera.height,surface_r32float);
	
	surface_set_target(camera.depthmap);
	draw_clear_alpha(0,0);
	u3d_camera_update(camera);
	shader_set(shd_prerender);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"vtype"),0.);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"ftype"),2.);
	event_perform(ev_draw,ev_draw_normal);
	shader_reset()
	surface_reset_target();
}

function u3d_camera_set_positionmap(camera) {
	if !surface_exists(camera.positionmap) camera.positionmap = surface_create(camera.width,camera.height,surface_rgba32float);
	surface_set_target(camera.positionmap);
	draw_clear_alpha(0,0);
	u3d_camera_update(camera);
	shader_set(shd_prerender);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"vtype"),0.);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"ftype"),3.);
	event_perform(ev_draw,ev_draw_normal);
	shader_reset()
	surface_reset_target();
}

function u3d_camera_set_lightmap(camera) {
	if !surface_exists(camera.lightmap) camera.lightmap = surface_create(camera.width,camera.height,surface_rgba32float);
	
	surface_set_target(camera.lightmap);
	draw_clear_alpha(0,0);
	u3d_camera_update(camera);
	shader_set(shd_prerender);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"vtype"),1.);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"ftype"),8.);
	event_user(4);
	shader_reset();
	surface_reset_target();
	
	/*var _temp = surface_create(camera.width,camera.height,surface_rgba32float);
	
	surface_set_target(_temp);
	draw_clear_alpha(0,0);
	u3d_camera_update(camera);
	shader_set(shd_prerender);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"vtype"),1.);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"ftype"),8.);
	event_user(0);
	shader_reset();
	surface_reset_target();
	
	u3d_enable(false,camera);
	
	surface_set_target(camera.lightmap);
	shader_set(shd_prerender);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"vtype"),0.);
	shader_set_uniform_f(shader_get_uniform(shd_prerender,"ftype"),9.);
	draw_surface(_temp,0,0);
	shader_reset();
	surface_reset_target();
	
	surface_free(_temp);
	u3d_enable(true,camera);*/
}
	
function u3d_camera_light_apply(camera) {
	if !surface_exists(camera.scene) camera.scene = surface_create(camera.width,camera.height);
	
	surface_set_target(camera.scene); 
	shader_set(shd_lighting);
	shader_set_uniform_matrix_array(shader_get_uniform(shader_current(),"mView"),camera.view);
	shader_set_uniform_matrix_array(shader_get_uniform(shader_current(),"mProj"),camera.projection);
	texture_set_stage(shader_get_sampler_index(shader_current(),"lightmap"),surface_get_texture(camera.lightmap));
	texture_set_stage(shader_get_sampler_index(shader_current(),"depthmap"),surface_get_texture(camera.depthmap));
	draw_surface(camera.normalmap,0,0);
	shader_reset();
	surface_reset_target();
}

#endregion
////////////////////////////////////////////////////////////////
function u3d_light() constructor {
	x = 0;
	y = 0;
	z = 0;
	
	length = 1;
	shape = undefined;
}

function u3d_light_set(ind,x,y,z,size) {
	ind.x = x;
	ind.y = y;
	ind.z = z;
	ind.length = size;
	
}
	
/////////////////////////////////////////////////////////////////
#region other
function u3d_point_direction(x1,y1,z1,x2,y2,z2) {
	var length = point_distance_3d(x1,y1,z1,x2,y2,z2);
	var normal_x = (x2-x1)/length;
	var normal_y = (y2-y1)/length;
	var normal_z = (z2-z1)/length;
	var yaw = darctan2(normal_y,-normal_x)+180;
	var pitch = darcsin(normal_z);

	return [yaw,pitch];
}

function u3d_lengthdir_x(_len,_yaw,_pitch) {
	return dcos(_yaw) * dcos(_pitch) * _len;
}

function u3d_lengthdir_y(_len,_yaw,_pitch) {
	return -dsin(_yaw) * dcos(_pitch) * _len;
}

function u3d_lengthdir_z(_len,_pitch) {
	return dtan(_pitch) * dcos(_pitch) * _len;
}
	
function u3d_place_meeting(_x,_y,_z,obj) {
	if !variable_instance_exists(self,"bb_top") exit;
	
	//self boundary
	var bz1 = obj.z + obj.bb_bottom;
	var bz2 = obj.z + obj.bb_top;
	
	for(var i = 0; i < instance_number(obj.object); i++) {
		var _i = instance_find(obj.object,i);
		
		if variable_instance_exists(_i,"bb_top") {
			
			//other boundary
			var iz1 = _i.z + _i.bb_bottom;
			var iz2 = _i.z + _i.bb_top;
			
			//me
			var az1 = bz1+(_z<0?_z:0);
			var az2 = bz2+(_z>0?_z:0);
	
			var cz1 = (az1 <= iz2 && az1 >= iz1)||(az2 <= iz2 && az2 >= iz1);
			var cz2 = (iz1 <= az2 && iz1 >= az1)||(iz2 <= az2 && iz2 >= az1);
			
			if (place_meeting(x+_x,y+_y,obj) && (cz1|cz2)) return true;
		}
	}
	return false;
}

function d3d_collide(dx,dy,dz,obj,num_iterations=2) {
	var k = .0001, steep = num_iterations;
	if (u3d_place_meeting(dx,0,0,obj)) {
		while( not u3d_place_meeting(sign(dx)*k,0,0,obj) ) { x+=sign(dx)*k; } 
		
		if (not u3d_place_meeting(sign(dx)*k, steep,0,obj)) { 
			while(u3d_place_meeting(sign(dx)*k, k,0,obj)) {y+=k;} x+=sign(dx)*k;
		}
		else if (not u3d_place_meeting(sign(dx)*k,-steep,0,obj)) { 
			while(u3d_place_meeting(sign(dx)*k,-k,0,obj)) {y-=k;} x+=sign(dx)*k;
		}
		
		hspeed = 0;
	}

	if (u3d_place_meeting(0,dy,0,obj)) {
		while( not u3d_place_meeting(0,sign(dy)*k,0,obj) ) { y+=sign(dy)*k; } 
		
		if (not u3d_place_meeting(steep,sign(dy)*k,0,obj)) {
			while(u3d_place_meeting(k,sign(dy)*k,0,obj)) {x+=k;} y+=sign(dy)*k;
		}
		else if (not u3d_place_meeting(-steep,sign(dy)*k,0,obj)) {
			while(u3d_place_meeting(-k,sign(dy)*k,0,obj)) {x-=k;} y+=sign(dy)*k;
		}
		
		vspeed = 0;
	}

	if (u3d_place_meeting(0,0,dz,obj)) {
		while( not u3d_place_meeting(0,0,sign(dz)*k,obj) ) { z+=sign(dz)*k; } 
		
		dz = 0;
	}
}
#endregion