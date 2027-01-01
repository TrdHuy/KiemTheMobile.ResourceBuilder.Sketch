shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bụi tơ sáng thành vành quanh chân, dải khí mảnh trắng, lục, lam và tím xoắn vút lên quanh người.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 95.0, 1) = 58.0; // Vành rộng
uniform float cao : hint_range(30.0, 170.0, 1) = 116.0; // Xoắn cao
uniform float bui_to : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi tơ
uniform float day_xoan : hint_range(0.0, 2.0, 0.01) = 1.0; // Dải xoắn
uniform float nhuom : hint_range(0.0, 2.0, 0.01) = 1.0; // Màu lạ trên dải

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.05, 0.38, 0.10); // Màu đậm
uniform vec3 giua : source_color = vec3(0.34, 0.80, 0.28); // Màu chính
uniform vec3 sang : source_color = vec3(0.92, 1.0, 0.70); // Màu sáng
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,40.0);float hien=smoothstep(0.03,0.15,t),tat=1.0-smoothstep(0.66,0.96,t),x=smoothstep(0.20,0.52,t);vec4 o=vec4(0.0);
	vec2 d=p/vec2(1.0,0.66),u=d+(vec2(may(p/8.0+2.0),may(p/8.0+37.0))-0.5)*24.0;float r=length(u),n=may(p/7.5+vec2(0.0,t*2.0)),n2=min_hat(p/3.3+vec2(t*3.0,0.0)),to=exp(-pow(abs(n-0.5)/0.050,1.4))+0.8*exp(-pow(abs(n2-0.5)/0.090,1.4)),v=exp(-pow((r-ban_kinh*mix(0.82,0.88,x))/(ban_kinh*mix(0.30,0.46,x)),2.0));
	o=vec4(mix(toi,giua,0.35),0.70)*v*mix(0.80,0.50,x)*hien*tat*bui_to;o=cong(o,vec4(mix(giua,sang,mix(0.70,0.10,x)*(0.6+0.6*n2)),0.85)*v*min(to,1.0)*mix(0.95,0.55,x)*hien*tat*bui_to);
	float cu=v*(1.0-x)*smoothstep(0.30,0.80,abs(p.x)/ban_kinh);o=cong(o,vec4(mix(giua,sang,0.55),0.85)*cu*smoothstep(0.36,0.58,n+0.25*cu)*0.85*hien*bui_to);
	// dải xoắn: đường sin quanh trục, nửa sau mờ hơn
	float moc=ra(t/0.40),f=0.0,g=0.0;vec3 c=vec3(0.0);for(float i=0.0;i<7.0;i+=1.0){vec2 z=bam(i*3.1+hat_giong),z2=bam(i*4.7+2.0);float H=cao*(0.65+0.45*z.x)*moc,y=(p.y-10.0+16.0*z2.y)/-H;if(y<0.0||y>1.0)continue;float pha=y*(5.0+3.0*z.y)*(z2.x<0.4?-1.0:1.0)+i*2.1+t*6.0,R=ban_kinh*(0.62-0.22*y)*(0.65+0.45*z2.y),q=p.x-sin(pha)*R,do_=abs(cos(pha)*R*(5.0+3.0*z.y)/H),e=abs(q)/sqrt(1.0+do_*do_),w=(0.8+1.5*z.y*z.y)*sin(y*3.1416),a=(1.0-smoothstep(w*0.4,w+0.6,e))*smoothstep(0.0,0.18,y)*(1.0-smoothstep(0.72,1.0,y))*(0.42+0.58*smoothstep(-0.5,0.6,cos(pha)));
		vec3 m=i<3.0?mix(giua,vec3(0.94,1.0,0.94),0.70):(i<5.0?vec3(0.22,0.86,0.92):vec3(0.86,0.72,0.98));c+=mix(mix(giua,sang,0.5),m,nhuom)*a;f+=a;g+=exp(-e*e/22.0)*a*0.0+exp(-e*e/20.0)*smoothstep(0.0,0.2,y)*(1.0-smoothstep(0.7,1.0,y))*step(i,2.5);}
	c/=max(f,0.001);o=cong(o,vec4(giua,0.5)*min(g,1.0)*0.36*tat*hien*(1.0-x*0.6));o=cong(o,vec4(c,0.92)*min(f,1.0)*0.95*day_xoan*hien*(1.0-smoothstep(0.74,0.99,t)));COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
