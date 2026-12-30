varying vec2 v_vTexcoord;

uniform mat4 mView;
uniform mat4 mProj;
uniform sampler2D lightmap;
uniform sampler2D depthmap;

/////////////////////////////////////////////////////////////////////////////////////
float cm_decode(int index, float n) { return mod(floor(n/pow(2.,float(index))),2.); }

/////////////////////////////////////////////////////////////////////////////////////
vec3 viewPosition() { return -(mView[3] * mView).xyz; }

float getDepth(mat4 V, vec3 M) { return abs((V * vec4(M,1.)).z); }

vec2 getCoords(vec3 pos, mat4 V, mat4 P) {
    float ww = V[0].z * pos.x + V[1].z * pos.y + V[2].z * pos.z + V[3].z;
    if (ww < 0.01) { return vec2(-1., -1.); }
	
    float cx = P[2].x + P[0].x * (V[0].x * pos.x + V[1].x * pos.y + V[2].x * pos.z + V[3].x) / ww;
    float cy = P[2].y + P[1].y * (V[0].y * pos.x + V[1].y * pos.y + V[2].y * pos.z + V[3].y) / ww;

    return vec2(.5 + .5 * cx, .5 - .5 * cy);
}

vec3 depthToPosition(float depth, vec2 uv) {
	vec2 oc = (2. * (uv - .5)) / vec2(mProj[0].x,mProj[1].y);
	
	float mx = mView[0].z + oc.x * mView[0].x + oc.y * mView[0].y;
	float my = mView[1].z + oc.x * mView[1].x + oc.y * mView[1].y;
	float mz = mView[2].z + oc.x * mView[2].x + oc.y * mView[2].y;
					  
	return viewPosition() + (vec3(mx,my,mz) * depth);
}
//////////////////////////////////////////////////////////////////////////////////////
void main()
{
	vec4 lightscene = texture2D(lightmap,v_vTexcoord);
	
	if (lightscene.a < .1) discard;
	
	vec4 color = vec4(0.);
	
	float c = 0.;
	for(int l = 0; l < 16; l++) {
			float d = cm_decode(l,lightsource.r);
			
			if (d > 0.) {
				//perform light rendering
				vec4 lp = lightpos[l].xyzw;
				vec4 lc = lightcol[l].rgba;
				
				//find the 3d position of the edge according to where the eye meets the light source
				
				//check if there is no occlusion within the sight of that position
				
				//perform color gradience
				color += mix(lc,vec4(0.),p-lp);
				
				c+=1.;
			}
			
	}
	color.rgb /= c;
	color.a = min(color.a,1.);
    gl_FragColor = v_vColour * texture2D( gm_BaseTexture, v_vTexcoord );
}