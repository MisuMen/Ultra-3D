varying vec2 v_vTexcoord;
varying vec3 v_vNormal;
varying vec3 v_lNormal;
varying vec4 v_vColour;
varying float v_fDepth;
varying vec3 v_vPosition;

uniform float ftype;

void main() {
	
	gl_FragColor = v_vColour * texture2D( gm_BaseTexture, v_vTexcoord );
    
	if (texture2D( gm_BaseTexture, v_vTexcoord ).a < .1) discard;
	
	if (ftype < 1.) { gl_FragColor = v_vColour * texture2D( gm_BaseTexture, v_vTexcoord ); }
	else if (ftype < 2.) { gl_FragColor = vec4( v_vNormal * .5 + .5, 1. ); }
	else if (ftype < 3.) { gl_FragColor = vec4( v_fDepth, 0.,0.,1. ); }
	else if (ftype < 4.) { gl_FragColor = vec4( v_vPosition ,1. ); }
	else if (ftype < 5.) { gl_FragColor = vec4( v_lNormal * .5 + .5, 1. ); }
	//else if (ftype < 5.) { gl_FragColor = vec4( v_fDepth, 0.,0.,1. ); }
	
}