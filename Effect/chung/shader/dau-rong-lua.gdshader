shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đầu rồng bay, từ cổ tan thành đuôi lửa. Khuôn lưới 8 hướng (hàng) x 1 dáng, kênh B là sừng và râu. Lặp được.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float co_dau : hint_range(0.5, 1.6, 0.01) = 1.0; // Cỡ đầu rồng
uniform float mui : hint_range(20.0, 100.0, 1) = 66.0; // Mũi rồng cách tâm
uniform float nang : hint_range(-20.0, 40.0, 1) = 10.0; // Nâng lên
uniform float dau_dac : hint_range(0.1, 1.0, 0.01) = 0.95; // Độ đặc của đầu
uniform float co_dai : hint_range(10.0, 140.0, 1) = 56.0; // Cổ rõ tới đâu
uniform float dai_lua : hint_range(40.0, 200.0, 1) = 150.0; // Đuôi lửa dài
uniform float rong_lua : hint_range(4.0, 40.0, 0.5) = 17.0; // Đuôi lửa rộng
uniform float lua_duoi : hint_range(0.0, 2.0, 0.01) = 1.0; // Đuôi lửa đậm
uniform float uon : hint_range(0.0, 14.0, 0.1) = 3.0; // Đuôi phất
uniform float soi : hint_range(0.0, 2.0, 0.01) = 0.0; // Sợi sáng quanh đầu
uniform float rau : hint_range(0.0, 2.0, 0.01) = 1.0; // Sừng và râu sáng
uniform float quang_dau : hint_range(0.0, 2.0, 0.01) = 0.8; // Quầng sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.74, 0.27, 0.0); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.64, 0.03); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.93, 0.40); // Màu sáng
uniform vec3 mau_rau : source_color = vec3(1.0, 0.97, 0.80); // Màu sừng và râu
group_uniforms;

const vec2 LUOI=vec2(1.0,8.0);
vec2 bay(float g){return vec2(cos(g),sin(g)*0.77);}   // camera nhìn chếch: hướng lên xuống ngắn lại

void fragment(){
	vec2 b=bay(huong),v=normalize(b),n=vec2(-v.y,v.x),p=diem(UV)+vec2(0.0,nang)-b*mui;   // gốc p là mũi rồng
	float hang=mod(floor((huong-PI2*0.25)/(PI2*0.125)+0.5)+16.0,8.0),L=length(b);
	vec2 vh=normalize(bay(PI2*(0.25+0.125*hang))),cell=vec2(textureSize(vat,0))/LUOI;
	float s=-dot(p,v)/L,w=dot(p,n);   // s: khoảng cách sau mũi, đã bù phối cảnh
	float phat=uon*smoothstep(20.0,120.0,s)*sin(PI2*(s/95.0-t));w-=phat;
	// lấy khuôn: xoay phần lệch giữa hướng bay và hướng vẽ, thân sau phất theo đuôi
	vec2 q=vh*dot(p,v)+vec2(-vh.y,vh.x)*(dot(p,n)-phat*0.6);
	float nua=(cell.x>240.0?84.0:90.0);vec2 k=(q*1.5/co_dau+vh*nua)/cell+0.5;vec3 m=vec3(0.0);
	if(k.x>0.01&&k.x<0.99&&k.y>0.004&&k.y<0.996)m=texture(vat,(vec2(0.0,hang)+k)/LUOI).rgb;
	float d=m.g<0.002?-16.0:(m.g-0.5)*32.0*co_dau;
	vec2 r=vec2(s,w);float n1=texture(nhieu,r*vec2(0.009,0.017)-vec2(t,0.0)).r,n2=texture(nhieu,r*vec2(0.022,0.036)-vec2(t,0.37)).r,nx=n1*0.55+n2*0.45;
	vec4 o=vec4(0.0);float h=clamp(s/dai_lua,0.0,1.0);
	// quầng thuôn ôm cả đầu và đuôi
	float rq=rong_lua*1.9*sqrt(max(1.0-h*0.75,0.0)),qq=length(vec2(min(s-14.0,0.0),w))/max(rq,1.0),hq=exp(-qq*qq*1.6)*(1.0-smoothstep(0.55,1.0,h));
	o=quang(hq*0.50*quang_dau,toi,giua,sang,0.42);
	// đuôi lửa: đầy ở cổ, thuôn và xé dần về cuối
	float be=rong_lua*smoothstep(2.0,34.0,s)*(1.0-pow(h,1.5)*0.72),y=abs(w)/max(be,0.5);
	float e=exp(-y*y*1.7)*(1.0-smoothstep(0.22,1.0,h))*(0.92+(nx-0.42)*(1.3+1.1*h))+0.12*exp(-y*y*0.9)*(1.0-h);e*=smoothstep(4.0,24.0,s)*(1.0-smoothstep(1.3,2.0,y))*(1.0-smoothstep(0.78,1.0,h));
	o=tren(quang(clamp(e,0.0,1.0)*(1.02-0.15*h)*min(lua_duoi,1.5),toi,giua,sang,0.95)*vec4(1.0,1.0,1.0,0.78),o);
	// sợi sáng ôm quanh đầu rồi vuốt về sau
	float g=0.0;if(soi>0.0){for(float i=0.0;i<130.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*4.7+1.0);float cu=fract(t+z2.y),lui=-9.0+z.x*z.x*84.0+cu*12.0,xa=(0.15+0.90*sqrt(z2.x))*rong_lua*1.55;
		float ben=z.y<0.5?-1.0:1.0,dai_=5.0+11.0*z2.y,xs=clamp((s-lui)/dai_,0.0,1.0),ys=ben*xa*sqrt(clamp((s+12.0)/46.0,0.0,1.0));
		float kc=length(vec2(max(max(lui-s,s-lui-dai_),0.0),w-ys));g+=exp(-kc*kc*4.5)*sin(xs*3.1416)*sin(cu*3.1416)*(0.45+0.55*z.x);}
		g=min(g*soi,1.0);}
	// đầu rồng: đặc ở mõm, hòa vào lửa từ cổ về sau
	float con=1.0-smoothstep(co_dai*0.55,co_dai*1.35,s+(0.5-nx)*46.0),a=smoothstep(-0.8,0.9,d)*con,x=smoothstep(0.05,0.95,m.r)*0.82+0.05+(nx-0.5)*0.20;
	vec3 c=mix(mix(toi,giua,smoothstep(0.04,0.50,x)),sang,smoothstep(0.60,1.02,x));float ria=(1.0-smoothstep(0.0,2.4,d))*a;c=mix(c,mix(toi,giua,0.55),ria*(0.25+0.45*dam()));
	o=tren(vec4(c,0.94)*a*dau_dac,o);o=cong(o,vec4(mix(giua,sang,0.65)*g,g*0.75));
	// sừng và râu: nét mảnh sáng nhất
	float rb=smoothstep(0.10,0.45,m.b)*min(rau,1.0)*(0.75+0.25*max(rau-1.0,0.0));o=tren(vec4(mix(giua,mau_rau,smoothstep(0.25,0.75,m.b)*min(rau,1.0))*rb,rb),o);
	COLOR=cuoi(o)*COLOR.a;
}
