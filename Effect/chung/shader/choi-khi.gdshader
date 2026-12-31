shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bồn khí sáng trên đất, các chuỗi hạt mọc vút lên như chồi, vòng mảnh dâng quanh và sao đỏ trắng lóe.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 110.0, 1) = 64.0; // Bán kính bồn
uniform float bon_khi : hint_range(0.0, 2.0, 0.01) = 1.0; // Bồn khí
uniform float so_choi : hint_range(2.0, 9.0, 1) = 6.0; // Số chồi
uniform float cao_choi : hint_range(30.0, 200.0, 1) = 160.0; // Chồi cao
uniform float vong_dang : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng dâng
uniform float sao : hint_range(0.0, 2.0, 0.01) = 1.0; // Sao lóe

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.46, 0.50, 0.04); // Màu bồn sẫm
uniform vec3 giua : source_color = vec3(0.86, 0.86, 0.10); // Màu bồn
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.60); // Màu sáng
uniform vec3 mau_choi : source_color = vec3(0.98, 0.62, 0.08); // Màu chồi
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,42.0),d=p/vec2(1.0,0.64);float hien=smoothstep(0.05,0.20,t),tat=1.0-smoothstep(0.72,0.99,t),r=length(d)/ban_kinh,a=atan(d.y,d.x);vec4 o=vec4(0.0);
	float n1=texture(nhieu,vec2(a*0.4775+t*0.7,r*1.6)).r,n2=may(p/11.0+vec2(t*3.0,0.0));
	// bồn: đáy gợn, thành là nhiều vòng mảnh lệch nhau
	o=vec4(mix(toi,giua,smoothstep(0.35,0.75,n2+0.25*smoothstep(-0.2,0.8,d.y/ban_kinh))),0.72)*(1.0-smoothstep(0.80,1.0,r))*(0.30+0.40*smoothstep(-0.4,0.9,d.y/ban_kinh)+0.35*smoothstep(0.55,0.95,r))*hien*tat*bon_khi;
	float v=0.0;for(float i=0.0;i<8.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong);vec2 q=(p+vec2((z.x-0.5)*8.0,(z.y-0.35)*24.0))/vec2(1.0,0.64);float e=(length(q)-ban_kinh*(0.86+0.20*z.x))/(0.8+1.4*z.y);v+=exp(-e*e)*(0.35+0.65*smoothstep(0.35,0.65,texture(nhieu,vec2(atan(q.y,q.x)*0.4775+t+z.x,z.y)).r));}
	v=min(v*0.62,1.0);o=cong(o,vec4(mix(giua,sang,0.55*v),0.75)*v*hien*tat*bon_khi);
	// vòng mảnh màu đồng dâng lên
	float g=0.0;for(float i=0.0;i<5.0;i+=1.0){float s=clamp(t*1.3-0.18-i*0.07,0.0,1.0);vec2 q=(p+vec2(0.0,(24.0+i*9.0)*s*1.5))/vec2(1.0,0.46);float e=(length(q)-ban_kinh*(0.92-0.05*i))/0.8;g+=exp(-e*e)*(0.35+0.65*smoothstep(-0.2,0.9,sin(atan(q.y,q.x)+i+t*4.0)))*smoothstep(0.0,0.2,s);}
	o=cong(o,vec4(mix(mau_choi,vec3(0.72,0.20,0.08),0.45),0.6)*min(g*0.62*vong_dang,1.0)*hien*tat);
	// chồi: chuỗi hạt mọc theo đường cong
	float c=0.0,q2=0.0;for(float i=0.0;i<so_choi;i+=1.0){vec2 z=bam(i*4.1+hat_giong),z2=bam(i*6.3+5.0);float x0=(i/(so_choi-1.0)-0.5)*ban_kinh*1.15+(z.x-0.5)*16.0,H=cao_choi*(0.50+0.50*z.y)*(i==floor(so_choi*0.5)?1.45:0.95),m=ra((t-0.08-0.06*z2.x)/0.62);
		for(float j=0.0;j<20.0;j+=1.0){float u=j/19.0;if(u>m)break;vec2 w=bam(i*17.0+j*2.3);vec2 h=p-vec2(x0*(1.0-0.45*u)+sin(u*3.4+z.x*6.0)*15.0*u+(w.x-0.5)*4.0,16.0-abs(x0)*0.12-H*u+(w.y-0.5)*4.0);float s=dot(h,h),co=(1.6+2.2*w.x)*(1.0-0.35*u);c+=exp(-s/(co*co));q2+=exp(-s/34.0);}}
	float tc=hien*(1.0-smoothstep(0.66,0.96,t));o=cong(o,vec4(mau_choi,0.5)*min(q2*0.22,0.8)*tc);c=min(c,1.0);o=cong(o,vec4(mix(mau_choi,sang,c*0.62),0.85)*c*tc);
	for(float i=0.0;i<9.0;i+=1.0){vec2 z=bam(i*3.9+hat_giong+1.0),z2=bam(i*5.1+8.0);vec2 q=p-vec2((z.x-0.5)*ban_kinh*2.0,10.0-ban_kinh*1.35*z.y);float s0=0.20+0.40*z2.x,co=1.5+1.9*z2.y,f=min(dom(q,co)*1.1+0.5*exp(-abs(q.x)*1.4-abs(q.y)*0.17)+0.5*exp(-abs(q.y)*1.4-abs(q.x)*0.17),1.0)*smoothstep(s0,s0+0.07,t)*(1.0-smoothstep(s0+0.16,s0+0.32,t))*sao;o=cong(o,vec4(mix(i<4.0?vec3(0.95,0.20,0.14):sang,vec3(1.0),smoothstep(0.35,0.9,f)),0.85)*f);}
	COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
