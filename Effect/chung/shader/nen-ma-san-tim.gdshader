shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đất tím đen loang ra, năm ngọn lửa ma ngọc lục cháy trên bệ đá đỏ sẫm, bóng cầu mờ úp phía trên, tia sáng lục quét ngang.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 100.0, 1) = 86.0; // Vùng tím rộng
uniform float cao_lua : hint_range(10.0, 70.0, 1) = 32.0; // Lửa ma cao
uniform float dat_tim : hint_range(0.0, 2.0, 0.01) = 1.0; // Đất tím
uniform float lua_ma : hint_range(0.0, 2.0, 0.01) = 1.0; // Lửa ma
uniform float cau_mo : hint_range(0.0, 2.0, 0.01) = 1.0; // Cầu mờ
uniform float tia_luc : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia lục

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.22, 0.14); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.76, 0.46); // Màu chính
uniform vec3 sang : source_color = vec3(0.66, 1.0, 0.80); // Màu sáng
uniform vec3 mau_dat : source_color = vec3(0.13, 0.05, 0.24); // Màu đất
uniform vec3 mau_da : source_color = vec3(0.26, 0.04, 0.02); // Màu bệ đá
uniform vec3 mau_tia : source_color = vec3(0.10, 0.50, 0.16); // Màu tia
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

vec2 cho(float i){return i<1.0?vec2(-30.0,2.0):(i<2.0?vec2(21.0,-6.0):(i<3.0?vec2(-32.0,32.0):(i<4.0?vec2(46.0,21.0):vec2(13.0,39.0))));}
void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,16.0),d=c/vec2(1.0,0.84);float r=length(d),R=ban_kinh*mix(0.84,1.0,ra(t/0.5)),hien=smoothstep(0.02,0.18,t),tat=1.0-smoothstep(0.70,0.96,t),n=may(p/11.0+vec2(0.0,t*1.5)),n2=may(p/5.0+7.0);vec4 o=vec4(0.0);
	o=vec4(vec3(0.05,0.05,0.06),1.0)*pow(1.0-smoothstep(0.25,1.0,r/R),1.2)*0.86*hien*tat*dat_tim;o=tren(vec4(mix(mau_dat*0.55,mau_dat*1.05,n2),0.95)*(1.0-smoothstep(0.35,0.95,r/R+(0.5-n)*0.7))*(0.45+0.7*n)*0.92*hien*tat*dat_tim,o);
	// bóng cầu úp
	float k=ra((t-0.08)/0.40);vec2 q=(p-vec2(0.0,mix(-22.0,-14.0,k)))/vec2(1.0,1.12);float Rc=ban_kinh*mix(0.24,0.74,k),l=length(q)/Rc,cm=smoothstep(0.08,0.18,t)*(1.0-smoothstep(0.42,0.66,t))*(1.0-smoothstep(0.1,0.7,q.y/Rc))*cau_mo;o=tren(vec4(0.17,0.20,0.17,0.62)*(exp(-pow((l-0.985)*Rc/1.3,2.0))*0.80+0.26*(1.0-smoothstep(0.98,1.0,l)))*cm,o);
	// tia sáng quét
	float f=0.0;for(float i=0.0;i<4.0;i+=1.0){float g=-1.25-0.5*i+t*(1.8+0.5*i)*(mod(i,2.0)<1.0?-0.55:0.45),s=(t-0.06-0.14*i)/0.46;vec2 u=vec2(cos(g),sin(g)),v=p-vec2(0.0,20.0);float x=dot(v,u),y=dot(v,vec2(-u.y,u.x));f+=exp(-pow(y/(1.8+max(x,0.0)*0.035),2.0))*smoothstep(-26.0,6.0,x)*(1.0-smoothstep(50.0,112.0,x))*smoothstep(0.0,0.25,s)*(1.0-smoothstep(0.65,1.0,s));}o=tren(vec4(mau_tia,0.72)*min(f,1.0)*0.46*tat*tia_luc,o);
	// phần khói ở trên là lớp mềm, không kẻ nét toon
	vec4 mem=o*((1.0-pow(1.0-min(o.a,0.995),2.4))/max(o.a,0.002));o=vec4(0.0);
	// bệ đá và lửa ma, mọc rồi tắt lệch nhịp
	for(float i=0.0;i<5.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),b=p-cho(i);float s=smoothstep(0.03+0.05*i,0.16+0.05*i,t)*(1.0-smoothstep(0.72+0.10*z.x,0.90+0.08*z.x,t)),hd=min_hat(p/2.4+i*7.0);vec2 e=b-vec2(0.0,1.0);float da=max(abs(e.x)*0.55+abs(e.y)*0.95,abs(e.y)*1.4)-4.6*(0.75+0.5*hd);o=tren(vec4(mix(vec3(0.05,0.01,0.01),mau_da*1.5,hd),0.96)*(1.0-smoothstep(-0.8,0.8,da))*s*lua_ma,o);
		float y=(-b.y-2.0)/(cao_lua*(0.55+0.45*s)),nl=may(vec2(b.x/4.0+i*5.0,(b.y+t*150.0)/6.0)),w=8.8*sqrt(max(1.0-y,0.0))*(0.62+0.38*sin(y*6.0-t*20.0+i)),x=abs(b.x-1.8*sin(y*5.0-t*16.0+i))/max(w,0.5),lm=smoothstep(-0.05,0.08,y)*(1.0-smoothstep(0.45,1.05,x+(0.5-nl)*1.1))*(1.0-smoothstep(0.70,1.0,y));mem=cong(mem,vec4(giua*0.7,0.36)*exp(-dot(b+vec2(0.0,cao_lua*0.45),(b+vec2(0.0,cao_lua*0.45))*vec2(1.6,0.6))/160.0)*0.55*s*lua_ma);o=tren(vec4(mix(mix(toi,giua,smoothstep(0.25,0.5,nl)),sang,smoothstep(0.55,0.75,nl)*(1.0-0.5*y)),0.92)*lm*s*lua_ma,o);}
	COLOR=cuoi(tren(net_chung(o,1.0,1.0,1.0),mem))*COLOR.a;
}
