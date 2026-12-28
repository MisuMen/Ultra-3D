varying vec2 v_vTexcoord;
varying vec3 v_vNormal;
varying vec3 v_lNormal;
varying vec4 v_vColour;
varying float v_fDepth;
varying vec3 v_vPosition;

uniform float ftype;

//////////////////////////////////////////////////
float cm_convert(int index, float n, float e) {
	
	float f = 0.;
	
	for(int i = 0; i < 16; i++) {
		float v = mod(floor(n/pow(2.,float(i))),2.);
		
		if (i == index) { v = e; }
		
		f += pow(2.,float(i)) * v;
	}
	return f;
}
//////////////////////////////////////////////////
void main() {
	
	gl_FragColor = v_vColour * texture2D( gm_BaseTexture, v_vTexcoord );
    
	if (texture2D( gm_BaseTexture, v_vTexcoord ).a < .1) discard;
	
	if (ftype < 1.) { gl_FragColor = v_vColour * texture2D( gm_BaseTexture, v_vTexcoord ); }
	else if (ftype < 2.) { gl_FragColor = vec4( v_vNormal * .5 + .5, 1. ); }
	else if (ftype < 3.) { gl_FragColor = vec4( v_fDepth, 0.,0.,1. ); }
	else if (ftype < 4.) { gl_FragColor = vec4( v_vPosition ,1. ); }
	else if (ftype < 5.) { gl_FragColor = vec4( v_lNormal * .5 + .5, 1. ); }
	else if (ftype < 6.) {  }
	else if (ftype < 7.) {  }
	else if (ftype < 8.) {  }
	else if (ftype < 9.) { 
		float n = 0.;
		float o = 0.;
		float bias = 2.;
		
		for(int l = 0; l < 3; l++) {
			
			float dist = 0.;
			
			float e = (dist < 1. - bias ? 1. : 0.);
			
			n = cm_convert(l,n,e);
			o = max(o,e);
		}
		
		gl_FragColor = vec4(n,0.,0.,1.);
	}
}