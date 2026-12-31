shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Ảo ảnh lửa múa gậy lao theo hướng đánh. Khuôn là lưới 8 hướng (hàng) x 5 tư thế (cột), kênh B là gậy. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float co_nguoi : hint_range(0.5, 2.0, 0.01) = 1.0; // Cỡ người
uniform float lao : hint_range(0.0, 90.0, 1) = 45.0; // Lao ra trước
uniform float nang : hint_range(0.0, 120.0, 1) = 70.0; // Nâng lên
uniform float than_trong : hint_range(0.1, 1.0, 0.01) = 0.86; // Độ đặc của thân
uniform float lua_xe : hint_range(0.0, 1.0, 0.01) = 0.35; // Lửa xé thân
uniform float gay_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Gậy sáng
uniform float bong_gay : hint_range(0.0, 1.5, 0.01) = 1.0; // Bóng gậy xòe
uniform float vet_lao : hint_range(0.0, 1.5, 0.01) = 0.6; // Vệt lao phía sau
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lấp lánh

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.62, 0.17, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.47, 0.05); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.90, 0.42); // Màu sáng
uniform vec3 mau_gay : source_color = vec3(1.0, 0.86, 0.22); // Màu gậy
group_uniforms;

const vec2 LUOI=vec2(5.0,8.0);
vec3 khuon(vec2 p,float khung_,float hang){
	vec2 c=vec2(textureSize(vat,0))/LUOI,w=p*1.5/(c*co_nguoi)+0.5;
	if(w.x<0.01||w.x>0.99||w.y<0.01||w.y>0.99)return vec3(0.0);
	return texture(vat,(vec2(khung_,hang)+w)/LUOI).rgb;
}

void fragment(){
	vec2 u=vec2(cos(huong),sin(huong)),n=vec2(-u.y,u.x),p=diem(UV)+vec2(0.0,nang)-u*vec2(lao,lao*0.7);
	float hang=mod(floor((huong-PI2*0.25)/(PI2*0.125)+0.5)+16.0,8.0),k=mod(floor(t*5.0+0.01),5.0);vec4 o=vec4(0.0);vec2 tam=vec2(0.0,12.0);   // tâm thân: động tác chồm tới trước
	float n1=texture(nhieu,p*0.011+vec2(0.0,t)).r,n2=texture(nhieu,p*0.027+vec2(t,t)).r,nx=n1*0.6+n2*0.4;
	vec3 m=khuon(p,k,hang);float d=(m.g-0.5)*32.0*co_nguoi;if(m.g<0.002)d=-16.0;
	// vệt lao: sợi mảnh song song hướng bay, chỉ ở phía sau
	for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*4.1+k*17.0+hat_giong),z2=bam(i*2.7+k*5.0+3.0);vec2 a=tam+n*(z.x-0.5)*70.0-u*(6.0+14.0*z2.x),b=a-u*(16.0+14.0*z.y);
		float g=clamp(dot(p-a,b-a)/dot(b-a,b-a),0.0,1.0),x=length(p-mix(a,b,g));o=cong(o,vec4(mix(toi,giua,0.6),0.7)*exp(-x*x*1.1)*(1.0-g)*0.6*vet_lao);}
	// hào quang và lưỡi lửa liếm quanh thân
	float hq=exp(-max(-d,0.0)*0.24)*smoothstep(-13.0,-6.0,d);o=tren(quang(hq*(0.34+0.5*smoothstep(0.35,0.7,nx)),toi,giua,sang,0.42),o);
	// bóng gậy xòe: bốn tư thế còn lại, mảnh và mờ dần theo tuổi, cộng vài đường quét quanh tay
	float bg=0.0;for(float i=1.0;i<3.0;i+=1.0){float q=khuon(p,mod(k+5.0-i,5.0),hang).b;bg+=smoothstep(0.03,0.12,q)*(hang<0.5?0.0:1.0)*(0.72-0.16*i);}
	for(float i=0.0;i<4.0;i+=1.0){vec2 z=bam(i*6.3+k*11.0+1.0);float g=(i+z.x*0.8)*0.785+k*0.63;vec2 v=vec2(cos(g),sin(g)*0.85)*(30.0+10.0*z.y),c=tam;
		float x=doan(p,c-v*0.8,c+v),r=length(p-c)/42.0;bg+=exp(-x*x*1.7)*0.55*(1.0-smoothstep(0.55,1.05,r));}
	bg*=1.0-smoothstep(34.0,70.0,length(p-tam));bg=min(bg*bong_gay,1.0);o=cong(o,vec4(mix(giua,mau_gay,0.4)*bg,bg*0.75));
	// thân: lửa trong, sáng ở khối nổi, viền rực thay cho nét đen
	float a=smoothstep(-0.8,0.9,d),e=smoothstep(0.08,0.92,m.r)*0.92+0.08+(nx-0.5)*lua_xe*0.5,ria=(1.0-smoothstep(0.0,3.2,d))*a;
	vec3 c=mix(mix(toi,giua,smoothstep(0.05,0.55,e)),sang,smoothstep(0.60,1.05,e));c=mix(c,mix(toi,giua,0.7),ria*0.6);float day=a*than_trong*mix(0.70,1.12,clamp(e,0.0,1.0))*(1.0-lua_xe*0.45*smoothstep(0.62,0.36,nx));
	day=clamp(day,0.0,1.0);o=tren(vec4(c*day,day*0.93),o);
	// gậy: sáng nhất, lõi trắng, quầng vàng
	float s=m.b,qg=0.0;for(float i=0.0;i<8.0;i+=1.0){float g=i*0.785;qg+=khuon(p+vec2(cos(g),sin(g))*3.4,k,hang).b;}
	qg=qg/8.0;o=cong(o,vec4(giua,0.55)*qg*0.8*gay_sang);float sg=smoothstep(0.15,0.48,s)*min(gay_sang,1.0);
	o=tren(vec4(mix(mau_gay,vec3(1.0,0.99,0.85),smoothstep(0.7,1.0,s)*0.75)*sg,sg),o);
	// sao nhỏ quanh gậy
	float l=0.0;for(float i=0.0;i<12.0;i+=1.0){vec2 z=bam(i*3.3+k*23.0+hat_giong),z2=bam(i*5.1+k*7.0+2.0);vec2 q=p-tam-vec2((z.x-0.5)*80.0,(z.y-0.5)*64.0);
		float r=0.7+1.0*z2.x*z2.x;l+=dom(q,r)+0.6*exp(-abs(q.x)*0.7/r-abs(q.y)*3.2)+0.6*exp(-abs(q.y)*0.7/r-abs(q.x)*3.2);}
	l=min(l*sao,1.0)*0.9;o=cong(o,vec4(mix(sang,vec3(1.0),0.55)*l,l*0.8));
	COLOR=cuoi(net_chung(o,1.0,1.0,0.0))*COLOR.a;
}
