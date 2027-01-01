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
uniform float do_nghieng : hint_range(0.3, 1.5, 0.01) = 1.0; // Nghiêng cả hình
group_uniforms;

// Tọa độ theo điểm ảnh trong game, gốc là tâm hình, y hướng xuống. Công cụ đã tính cỡ ô, co và lech vào UV.
// do_nghieng nén chiều dọc quanh gốc: nhỏ hơn 1 là ngả xuống mặt đất, 1 là giữ nguyên.
vec2 diem(vec2 uv){return (uv-0.5)*vec2(256.0,256.0/do_nghieng);}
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
// Nét chung cho hình tự pha màu: đưa cả hình qua hàm này ngay trong cuoi(). Ba số sau bật (1.0) hay bỏ (0.0) toon, vien,
// mep_mem; bỏ thông số mà shader đã tự dùng. toon = 0, vien = 0, mep_mem = 0.72 thì trả lại đúng hình cũ.
const float MEP_GOC = 0.72;
vec4 net_chung(vec4 o,float co_toon,float co_vien,float co_mep){
	float kt=co_toon*toon,kv=co_vien*vien,km=co_mep*(mep_mem-MEP_GOC);if(abs(km)<0.001)km=0.0;
	if(kt==0.0&&kv==0.0&&km==0.0)return o;
	o=clamp(o,0.0,1.0);float x=max(o.r,max(o.g,o.b)),phu=max(o.a,x),e=phu;vec3 c=o.rgb/max(phu,0.002);
	// mép: nhỏ hơn mốc thì gọn lại, lớn hơn thì phần mờ tan sớm hơn
	if(km<0.0)e=mix(e,max(e,0.55)*smoothstep(0.14,0.40,e),clamp(-km/(MEP_GOC-0.2),0.0,1.0));
	if(km>0.0)e*=mix(1.0,smoothstep(0.0,0.85,e),clamp(km/(1.4-MEP_GOC),0.0,1.0));
	float w=clamp(fwidth(e),0.010,0.08),sang_=max(c.r,max(c.g,c.b)),w2=clamp(fwidth(sang_),0.012,0.08),e0=e;
	// toon: độ phủ và độ sáng cùng gom thành bậc, mép bậc rộng cỡ 1,5 px
	if(kt>0.0){
		float b=0.32*smoothstep(0.10-w,0.10+w,e)+0.30*smoothstep(0.36-w,0.36+w,e)+0.38*smoothstep(0.70-w,0.70+w,e);e=mix(e,b,kt);
		float l=0.24+0.24*smoothstep(0.34-w2,0.34+w2,sang_)+0.26*smoothstep(0.60-w2,0.60+w2,sang_)+0.26*smoothstep(0.85-w2,0.85+w2,sang_);
		c*=mix(1.0,min(l/max(sang_,0.002),1.6),kt);
	}
	vec4 r=vec4(c*e,o.a*e/max(phu,0.002));
	// viền: một nét theo màu đậm của chính chỗ đó, chạy dọc mép hình
	if(kv>0.0){float v=smoothstep(0.24-w*2.4,0.24-w*1.0,e0)*(1.0-smoothstep(0.24+w*0.6,0.24+w*2.0,e0))*kv;r=vec4(c*0.20*v,v*0.92)+r*(1.0-v*0.92);}
	return r;
}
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

// Nét và mô-típ dùng lại
const float PI2 = 6.2831853;
mat2 xoay(float g){float c=cos(g),s=sin(g);return mat2(vec2(c,s),vec2(-s,c));}
float bien(float vao,float ra_){return muot(0.0,vao,t)*(1.0-muot(ra_,1.0,t));}   // hiện dần rồi tắt dần
vec2 vong(float k){return vec2(cos(t*PI2),sin(t*PI2))*k;}   // dời nhiễu theo vòng tròn để hiệu ứng lặp nối liền
vec4 cong(vec4 o,vec4 s){return o+s*(1.0-o.a*0.35);}
// nét sáng: d là khoảng cách tới nét, day là nửa bề dày; lõi sáng, viền đậm theo toon, quầng mềm bên ngoài
vec4 net_sang(float d,float day,vec3 toi,vec3 giua,vec3 sang,float duc){
	float than=1.0-smoothstep(day-0.5,day+0.7,d),loi=1.0-smoothstep(day*0.25,day*0.8+0.3,d);
	float bo=(1.0-smoothstep(day+0.9,day+2.0,d))*dam()*0.55,qu=exp(-max(d-day,0.0)/5.5)*0.34;
	vec4 o=vec4(giua*qu,qu*0.42); o=tren(vec4(toi*0.62*bo,bo),o);
	return tren(vec4(mix(giua,mix(sang,vec3(1.0),0.35),loi)*than,than*0.94),o)*duc;
}
float doan(vec2 p,vec2 a,vec2 b){vec2 u=p-a,v=b-a;return length(u-v*clamp(dot(u,v)/dot(v,v),0.0,1.0));}
// khoảng cách tới tia sét từ a tới b, k đổi hình, lech là độ gãy
float tia_set_d(vec2 p,vec2 a,vec2 b,float k,float lech){
	vec2 v=b-a;float L=length(v);v/=L;vec2 u=p-a;float x=dot(u,v),y=dot(u,vec2(-v.y,v.x)),h=clamp(x/L,0.0,1.0);
	y-=(gap(x/17.0+k*3.3,k)*1.5+gap(x/6.0,k+7.0)*0.5)*lech*smoothstep(0.0,0.18,h)*(1.0-0.5*smoothstep(0.8,1.0,h));
	float ngoai=max(-x,x-L);return length(vec2(max(ngoai,0.0),y*0.86))+h*0.5;
}
float hop(vec2 p,vec2 b){vec2 d=abs(p)-b;return length(max(d,vec2(0.0)))+min(max(d.x,d.y),0.0);}
float bat_giac(vec2 p,float r){float g=PI2/8.0,a=atan(p.y,p.x);a=mod(a+g*0.5,g)-g*0.5;return length(p)*cos(a)-r;}
// tám quẻ quanh vòng bán kính r; quẻ giống nhau nên xoay 45 độ là trùng hình
float que(vec2 p,float r,float co){
	float g=PI2/8.0,a=atan(p.y,p.x);a=mod(a+g*0.5,g)-g*0.5;vec2 q=length(p)*vec2(cos(a),sin(a))-vec2(r,0.0);
	q.x-=clamp(floor(q.x/(co*0.42)+0.5),-1.0,1.0)*co*0.42;q.y=abs(q.y);
	float dai_=(r+q.x)*0.30;return hop(q-vec2(0.0,dai_*0.53),vec2(co*0.105,dai_*0.42));
}
// thái cực bán kính R: nhỏ hơn 0 là nửa sáng
float thai_cuc(vec2 p,float R){
	float a=length(p+vec2(0.0,R*0.5)),b=length(p-vec2(0.0,R*0.5));
	float s=min(max(-p.x,R*0.5-b),a-R*0.5);
	return min(max(s,R*0.16-a),b-R*0.16);
}
vec4 dia_thai_cuc(vec2 p,float R,float w,vec3 toi,vec3 giua,vec3 sang){
	float r=length(p),tron=1.0-smoothstep(R-w,R+w,r),s=smoothstep(w,-w,thai_cuc(p,R));
	float khoi=0.5+0.5*dot(p/R,normalize(DEN_CHINH.xy));   // sáng từ phải trên, rìa lạnh bên trái
	vec3 trang=mix(mix(giua,sang,0.55),vec3(1.0),dai(0.20,0.80,0.42,khoi)*0.85),den=mix(toi*0.30,toi*0.62,dai(0.3,1.0,0.7,khoi));
	return vec4(mix(den,trang,s)*tron,tron*0.96);
}
