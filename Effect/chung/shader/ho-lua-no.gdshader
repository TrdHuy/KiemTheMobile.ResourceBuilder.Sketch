shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hố lửa nổ tung: miệng hố sẫm nứt nẻ, lửa phụt, các tảng cháy văng lên, khói lửa đỏ trùm dần.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 90.0, 1) = 50.0; // Miệng hố rộng
uniform float bay_xa : hint_range(40.0, 180.0, 1) = 128.0; // Tảng văng xa
uniform float tang_chay : hint_range(0.0, 2.0, 0.01) = 1.0; // Tảng cháy
uniform float khoi_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói lửa
uniform float mieng_ho : hint_range(0.0, 2.0, 0.01) = 1.0; // Miệng hố

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.62, 0.07, 0.01); // Màu đậm
uniform vec3 giua : source_color = vec3(1.0, 0.46, 0.05); // Màu lửa
uniform vec3 sang : source_color = vec3(1.0, 0.90, 0.22); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

float ngon(vec2 p,float w,float c,float th,float y0,float s){   // độ nóng của ngọn lửa, gốc ở p = 0, cháy lên trên
	float y=-p.y/c,x=p.x;vec2 q=vec2(x/s,p.y/(s*1.7));float n=mix(may(q+vec2(0.0,t*5.0)+hat_giong),may(q+vec2(0.0,(t-1.0)*5.0)+hat_giong),t),n2=mix(may(q*2.3+vec2(9.0,t*9.0)),may(q*2.3+vec2(9.0,(t-1.0)*9.0)),t);
	float rong=w*mix(1.0,th,clamp(y,0.0,1.0)),e=(x+(n-0.5)*w*0.7*clamp(y+0.2,0.0,1.0))/rong,doc=y>y0?(y-y0)*1.25:(y0-y)*0.9;
	return (1.28-doc-e*e*0.85+(n-0.5)*1.15+(n2-0.5)*0.75)*smoothstep(-0.16,0.10,y+(n2-0.5)*0.30);
}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,42.0),d=p/vec2(1.0,0.58);float r=length(d),a=atan(d.y,d.x),hien=smoothstep(-0.05,0.05,t),tat=1.0-smoothstep(0.74,0.99,t);vec4 o=vec4(0.0);
	float n=may(p/17.0+vec2(0.0,t*2.0)),n2=may(p/6.0+vec2(5.0,t*3.0)),nong=smoothstep(0.22,0.60,t);
	// khói lửa nền
	float Rk=ban_kinh*mix(1.9,2.35,ra(t)),x=length((p+vec2(0.0,10.0))/vec2(1.0,0.72))/Rk+(0.5-n)*0.72,k=1.0-smoothstep(0.45,1.02,x);vec3 ck=mix(mix(toi*1.1,giua*0.75,0.45),mix(toi*1.3,giua,smoothstep(0.42,0.70,n2)*0.55),nong);o=vec4(ck,0.80)*k*mix(0.36,0.80,nong)*(0.55+0.75*n2)*khoi_lua*hien*tat;
	// miệng hố và vết nứt tỏa ra
	float g=PI2/17.0,ii=floor(a/g+0.5),z=o_bam(vec2(mod(ii,17.0),3.0)),na=abs(a-ii*g+(z-0.5)*0.16)*r,L=ban_kinh*(1.05+0.62*z),vn=(1.0-smoothstep(0.4,2.2*(1.0-r/L)+0.6,na))*(1.0-smoothstep(L*0.85,L,r))*step(ban_kinh*0.6,r);
	float mb=1.0-smoothstep(0.90,1.02,r/ban_kinh+(0.5-n2)*0.42);vec3 cm=mix(vec3(0.13,0.02,0.01),mix(toi,giua,0.45),smoothstep(0.50,0.74,n2+0.25*smoothstep(0.55,0.95,r/ban_kinh)));float mo=(1.0-0.75*nong)*hien*mieng_ho;o=tren(vec4(cm,1.0)*mb*0.92*mo,o);o=tren(vec4(mix(vec3(0.15,0.03,0.0),giua,0.32),1.0)*vn*0.80*mo,o);
	// lửa phụt lúc đầu
	float h=ngon(p-vec2(0.0,8.0),ban_kinh*0.52,118.0,0.45,0.10,9.0)-smoothstep(0.10,0.42,t)*1.5,f=smoothstep(0.10,0.55,h)*hien;o=tren(vec4(mix(mix(toi,giua,smoothstep(0.2,0.6,h)),sang,smoothstep(0.55,1.05,h)),0.92)*f*0.92,o);
	// tảng cháy: đa giác sáng một phía, viền sẫm, văng lên rồi nguội thành khói
	for(float i=0.0;i<34.0;i+=1.0){vec2 b=bam(i*3.7+hat_giong),b2=bam(i*5.3+4.0);float gx=(b.x-0.5)*2.0,s=clamp(t*1.30-0.42*b2.x*b2.x+0.04,0.0,1.0);vec2 c=vec2(gx*ban_kinh*(0.55+1.15*ra(s)),-bay_xa*(0.20+1.15*b.y)*ra(s*1.15)*(1.0-0.55*abs(gx))+38.0*s*s);vec2 q=xoay(b2.y*6.0+s*2.0*(b.x-0.5))*(p-c);float co=(2.6+6.4*b2.x)*(0.55+0.55*sin(clamp(s*1.2,0.0,1.0)*3.1416)),e=max(abs(q.x)*0.86+q.y*0.55,-q.y*1.05+abs(q.x)*0.25)-co*(0.72+0.42*min_hat(q/3.0+i*9.0));
		float th=(1.0-smoothstep(-0.6,0.8,e))*smoothstep(0.05,0.18,s)*(1.0-smoothstep(0.72,0.98,s))*tang_chay,sg=smoothstep(-0.7,0.6,(q.x+q.y*0.6)/co+(min_hat(q/2.2+i)-0.5)*1.1),cao_=smoothstep(0.55,1.0,-c.y/bay_xa);vec3 ct=mix(mix(vec3(0.20,0.03,0.0),giua,smoothstep(0.15,0.55,sg)),sang,smoothstep(0.55,0.95,sg));o=tren(vec4(mix(ct,vec3(0.26,0.22,0.18),cao_*0.85),1.0)*th*mix(0.94,0.45,cao_),o);}
	COLOR=cuoi(o)*COLOR.a;
}
