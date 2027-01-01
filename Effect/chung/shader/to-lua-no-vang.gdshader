shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Tia vàng chớp tỏa ngang, tơ lửa rối cuộn thành bầu vút lên trên nửa vành hạt sáng, rồi nổ thành quầng vàng rực viền tơ xù.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 110.0, 1) = 74.0; // Quầng nổ rộng
uniform float cao_to : hint_range(40.0, 140.0, 1) = 118.0; // Tơ vút cao
uniform float tia_dau : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia đầu
uniform float to_lua : hint_range(0.0, 2.0, 0.01) = 1.0; // Tơ lửa
uniform float vanh_hat : hint_range(0.0, 2.0, 0.01) = 1.0; // Vành hạt
uniform float no_vang : hint_range(0.0, 2.0, 0.01) = 1.0; // Nổ vàng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.52, 0.34, 0.02); // Màu đậm
uniform vec3 giua : source_color = vec3(0.98, 0.78, 0.10); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 1.0, 0.70); // Màu sáng
uniform vec3 mau_cam : source_color = vec3(0.86, 0.46, 0.06); // Màu cam
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV),c=p-vec2(0.0,20.0),d=c/vec2(1.0,0.70);float r=length(d),g=atan(d.x,d.y);vec4 o=vec4(0.0);
	// quầng dẹt và tia ở đầu
	float k0=1.0-smoothstep(0.02,0.16,t);o=vec4(0.50,0.52,0.08,0.60)*(1.0-smoothstep(0.1,1.0,r/(ban_kinh*mix(1.35,0.9,t/0.16))))*0.70*k0*tia_dau;
	float ti=0.0;for(float i=0.0;i<24.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float gg=(i+z.x*0.7)/24.0*PI2,L=ban_kinh*(0.75+0.65*z.y),s=smoothstep(0.02,0.14,t);vec2 u=vec2(cos(gg),sin(gg)*0.78);float x=dot(c,u)/L,y=abs(dot(c,vec2(-u.y,u.x)));ti+=(1.0-smoothstep(0.2,1.0,y/(2.4*sin(clamp((x-0.12-0.2*s)/0.75,0.0,1.0)*3.14)+0.05)))*step(0.13+0.2*s,x)*step(x,0.95);}o=cong(o,vec4(mix(mau_cam,sang,0.45*min(ti,1.0)),0.86)*min(ti,1.0)*smoothstep(0.0,0.05,t)*(1.0-smoothstep(0.10,0.20,t))*tia_dau);
	// bầu tơ: gân nhiễu cuộn trong dáng bình cổ cao
	float hb=smoothstep(0.12,0.26,t)*(1.0-smoothstep(0.52,0.66,t)),kb=ra((t-0.12)/0.30),y=c.y,W=ban_kinh*0.48*kb,Hc=cao_to*mix(0.4,1.0,smoothstep(0.16,0.50,t));float cc=mix(W*0.62,W*0.20,clamp(-y/Hc,0.0,1.0)),w=max(sqrt(max(1.0-pow((y-2.0)/(W*0.80+1.0),2.0),0.0))*W,y<0.0&&y>-Hc?cc:0.0);
	vec2 bx=vec2(may(p/13.0+vec2(1.0,t*4.0)),may(p/13.0+vec2(8.0,t*4.0)))*16.0;float n1=min_hat((p+bx)/5.5+vec2(0.0,t*6.0)),n2=min_hat((p*1.3-bx)/6.0+vec2(5.0,t*7.0)),ga=max(1.0-smoothstep(0.02,0.11,abs(n1-0.5)),1.0-smoothstep(0.02,0.10,abs(n2-0.5))),mk=1.0-smoothstep(w*0.75,w*1.1+2.0,abs(c.x+5.0*sin(y*0.07+t*9.0)*smoothstep(0.0,-40.0,y)));
	o=cong(o,vec4(mix(toi,giua,0.3),0.6)*exp(-dot(d,d)/(W*W*1.5+1.0))*0.80*hb*to_lua);o=cong(o,vec4(mix(giua,sang,0.3*n1),0.92)*ga*mk*step(0.5,w)*smoothstep(-Hc,-Hc*0.6,y)*hb*to_lua);
	// nửa vành hạt phía trước
	float Rv=ban_kinh*0.62*kb,gt=atan(d.y,d.x),hv=pow(max(sin(gt),0.0),0.7),ha=0.55+0.45*sin(gt*46.0);o=cong(o,vec4(mix(giua,sang,0.6),0.94)*exp(-pow((r-Rv)/1.8,2.0))*hv*ha*hb*vanh_hat);o=cong(o,vec4(giua,0.5)*exp(-pow((r-Rv)/6.0,2.0))*(0.25+0.6*hv)*0.62*hb*vanh_hat);
	// nổ: quầng rực, tơ xù quanh mép
	float hn=smoothstep(0.46,0.60,t)*(1.0-smoothstep(0.86,1.0,t)),Rn=ban_kinh*mix(0.50,1.05,ra((t-0.46)/0.45)),nn=may(p/9.0+3.0),to=min_hat(vec2(abs(g)*17.0+3.0,r/22.0)),s=r/Rn,nhat=smoothstep(0.68,0.88,t);
	o=cong(o,vec4(mix(mix(mau_cam,giua,smoothstep(0.75,0.35,s)),vec3(0.62,0.56,0.34),nhat),0.82)*(1.0-smoothstep(0.30,0.96,s+(0.5-nn)*0.45+(0.5-to)*0.22))*hn*no_vang);o=cong(o,vec4(sang,0.96)*exp(-s*s*7.5)*(0.75+0.4*to)*hn*(1.0-0.85*nhat)*no_vang);
	float q1=min_hat((p+bx*0.7)/4.5+9.0);o=cong(o,vec4(giua,0.82)*(1.0-smoothstep(0.02,0.11,abs(q1-0.5)))*smoothstep(0.58,0.78,s)*(1.0-smoothstep(0.92,1.10,s+(0.5-nn)*0.3))*0.46*hn*no_vang);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
