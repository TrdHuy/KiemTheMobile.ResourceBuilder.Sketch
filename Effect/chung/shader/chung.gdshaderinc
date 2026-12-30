// Phần chung của mọi shader hiệu ứng. Contract: Effect/README.md.
// Trộn premultiplied: rgb cộng vào nền, a che nền. rgb lớn hơn a thì phần dư là cộng sáng.

// Công cụ đặt, không chỉnh trong file thông số.
uniform float t = 0.0;
uniform float hat_giong = 0.0;
uniform float huong = 0.0;
uniform sampler2D nhieu : repeat_enable, filter_linear;

group_uniforms Chung;
uniform float toon : hint_range(0.0, 1.0, 0.01) = 0.5; // Nét toon
uniform float vien : hint_range(0.0, 1.0, 0.01) = 0.6; // Viền
uniform float do_duc : hint_range(0.2, 3.0, 0.01) = 1.0; // Độ đục
uniform float do_sang : hint_range(0.4, 2.0, 0.01) = 1.0; // Độ sáng
uniform float do_ruc : hint_range(0.0, 2.0, 0.01) = 1.0; // Độ rực màu
uniform float mep_mem : hint_range(0.2, 1.4, 0.01) = 0.72; // Mép mềm
group_uniforms;

// Tọa độ theo điểm ảnh trong game, gốc là tâm hình, y hướng xuống. Công cụ đã tính cỡ ô, co và lech vào UV.
vec2 diem(vec2 uv){return (uv-0.5)*256.0;}
float muot(float a,float b,float x){return smoothstep(a,b,x);}
float ra(float x){x=clamp(x,0.0,1.0);return 1.0-(1.0-x)*(1.0-x)*(1.0-x);}
// số ngẫu nhiên tính bằng số nguyên: GPU nào cũng ra cùng một kết quả (dùng sin thì mỗi máy một khác)
uint xao(uint x){x^=x>>16u;x*=0x7feb352du;x^=x>>15u;x*=0x846ca68bu;x^=x>>16u;return x;}
vec2 bam(float n){uint k=uint(int(floor(n*50.0+0.5))+100000);return vec2(float(xao(k)&65535u),float(xao(k+7919u)&65535u))/65535.0;}
// đường gấp khúc: các nút ngẫu nhiên nối thẳng, dùng cho tia sét
float gap(float x,float k){float i=floor(x),f=x-i;return mix(bam(i*1.7+k*9.1).x,bam((i+1.0)*1.7+k*9.1).x,f)-0.5;}
// chấm sáng văng ra trong lưới cực
float tia_lua(vec2 p,float n,float s,float xa){
	float o=0.0;
	for(float i=0.0;i<n;i+=1.0){vec2 b=bam(i*3.7+hat_giong*41.0+n);float g=b.x*6.2832,d=xa*(0.25+0.95*b.y);vec2 u=vec2(cos(g),sin(g));vec2 q=p-u*d;float doc=dot(q,u),ngang=dot(q,vec2(-u.y,u.x));float e=ngang*ngang+doc*doc*s;o+=1.2/(0.8+e*0.9)+0.08*exp(-sqrt(e)*0.35);}
	return o;
}
// màu lửa theo nhiệt 0..1: đỏ sẫm, cam, vàng, trắng
vec3 lua(float h){h=clamp(h,0.0,1.3);return vec3(min(1.0,h*2.3),clamp(h*1.22-0.20,0.0,1.0),clamp(h*1.75-1.05,0.0,1.0));}

// Style A3: ba tông màu, sáng từ phải, thân trong để thấy nhân vật.
const vec3 DEN_CHINH = vec3(0.46,-0.60,0.66);
// bước cuối: rực, sáng, đục. Các biến này chỉnh được lúc chạy
vec4 cuoi(vec4 o){o=clamp(o,0.0,1.0);float a=1.0-pow(1.0-min(o.a,0.999),do_duc);float f=o.a>0.002?a/o.a:do_duc;vec3 c=o.rgb*f*do_sang;float x=dot(c,vec3(0.299,0.587,0.114));return clamp(vec4(mix(vec3(x),c,do_ruc),a),0.0,1.0);}
vec4 tren(vec4 a,vec4 b){return a+b*(1.0-a.a);}
// chuyển mềm <-> dải gọn: mép dải rộng cỡ 1,5 px nên không răng cưa
float dai(float a,float b,float g,float e){float w=clamp(fwidth(e)*0.8,0.012,0.06);return mix(smoothstep(a,b,e),smoothstep(g-w,g+w,e),toon);}
float dam(){return vien*smoothstep(0.0,0.6,toon);}   // toon = 0 thì không còn viền
float net(float e,float m){float w=clamp(fwidth(e),0.006,0.07);return smoothstep(m-w*1.7,m-w*0.5,e)*(1.0-smoothstep(m+w*0.5,m+w*1.7,e))*dam();}
vec3 muc(vec3 toi){return toi*0.42;}
vec3 tong(float e,vec3 toi,vec3 giua,vec3 sang){return mix(mix(toi,giua,dai(0.10,0.52,0.47,e)),sang,dai(0.50,0.95,0.68,e));}
// quầng sáng: luôn mềm, không viền
vec4 quang(float e,vec3 toi,vec3 giua,vec3 sang,float duc){float a=smoothstep(0.0,mep_mem,e)*duc;vec3 c=mix(mix(toi,giua,smoothstep(0.10,0.52,e)),sang,smoothstep(0.50,0.95,e));return vec4(c*a,a*0.86);}
// thân lửa: e 0..1, duc là độ đục lớn nhất; ăn theo toon và vien
vec4 lop(float e,vec3 toi,vec3 giua,vec3 sang,float duc){
	vec4 mem=quang(e,toi,giua,sang,duc);
	float w=clamp(fwidth(e)*0.8,0.012,0.06),k=0.50*mep_mem;
	float a=smoothstep(k-w,k+w,e)*duc*(0.78+0.22*smoothstep(k+0.30-w,k+0.30+w,e));
	vec3 c=mix(mix(mix(toi,giua,0.12),giua,smoothstep(k+0.13-w,k+0.13+w,e)),sang,smoothstep(k+0.36-w,k+0.36+w,e));
	float v=net(e,k)*min(duc*1.2,0.85);
	vec4 net_=mix(mem,tren(vec4(c*a,a*0.90),mem*0.55),toon);
	return tren(vec4(muc(toi)*v,v),net_);
}
float dom(vec2 d,float co){float r2=dot(d,d)/(co*co);return 1.0/(1.0+r2*3.2)*exp(-r2*0.35);}
