shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Đốm sáng bung ra đôi cánh lông xanh trước vầng cam, đĩa cam xoay dưới chân, cánh hóa vòng lông vũ và hạt sáng bay ra.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float rong_canh : hint_range(40.0, 220.0, 1) = 148.0; // Cánh rộng
uniform float cao_canh : hint_range(10.0, 120.0, 1) = 62.0; // Cánh cao
uniform float ban_kinh : hint_range(20.0, 120.0, 1) = 84.0; // Đĩa rộng
uniform float vang_cam : hint_range(0.0, 2.0, 0.01) = 1.0; // Vầng cam
uniform float dia_xoay : hint_range(0.0, 2.0, 0.01) = 1.0; // Đĩa xoay
uniform float vong_long : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng lông vũ

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.04, 0.42, 0.26); // Màu đậm
uniform vec3 giua : source_color = vec3(0.26, 0.88, 0.20); // Màu chính
uniform vec3 sang : source_color = vec3(0.94, 1.0, 0.76); // Màu sáng
uniform vec3 mau_dia : source_color = vec3(0.76, 0.30, 0.02); // Màu đĩa
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

// vật thể cỡ `co_` điểm ảnh đặt giữa gốc q; trả màu theo khối và viền sáng
vec4 ve_vat(vec2 q,vec2 co_){
	vec2 w=q/co_+0.5;if(w.x<0.0||w.x>1.0||w.y<0.0||w.y>1.0)return vec4(0.0);
	vec4 k=texture(vat,w);float d=(k.g-0.5)*48.0*co_.y/float(textureSize(vat,0).y),a=smoothstep(-0.6,0.7,d),ria=(1.0-smoothstep(0.3,2.0,d))*a;
	vec3 c=mix(mix(toi,giua,smoothstep(0.05,0.55,k.r)),sang,smoothstep(0.60,1.0,k.r)*0.75+ria*0.35);return vec4(c*a,a);
}

void fragment(){
	vec2 p=diem(UV);float tat=1.0-smoothstep(0.80,0.98,t);vec4 o=vec4(0.0);
	// đĩa cam xoay trên đất
	vec2 d=(p-vec2(0.0,58.0))/vec2(1.0,0.50);float r=length(d),a=atan(d.y,d.x),R=ban_kinh*(0.55+0.62*ra(t/0.75)),m=smoothstep(R*0.60,R*0.68,r)*(1.0-smoothstep(R*0.98,R*1.01,r)),k=smoothstep(-0.7,0.9,sin(a+t*5.0)),hd=smoothstep(0.08,0.20,t)*tat;o=vec4(mix(mau_dia*0.40,mau_dia,k),0.82)*m*(0.42+0.50*k)*hd*dia_xoay;
	float v=0.0;for(float i=0.0;i<4.0;i+=1.0){vec2 q=xoay((i-1.5)*0.10)*(p-vec2(0.0,58.0))/vec2(1.0,0.50+0.05*i);float l=length(q)-R*(0.99-0.10*i);v+=exp(-l*l/1.1)*(0.25+0.75*smoothstep(-0.4,0.9,sin(atan(q.y,q.x)*1.0+t*6.0+i*1.6)));}o=cong(o,vec4(mix(mau_dia,vec3(1.0,0.86,0.24),0.75),0.86)*min(v,1.0)*0.88*hd*dia_xoay);
	// vòng xanh dựng ngang người
	vec2 e=(p-vec2(0.0,mix(66.0,22.0,smoothstep(0.35,0.75,t))))/vec2(1.0,0.86);float vx=0.0;for(float i=0.0;i<2.0;i+=1.0){float l=(length(e)-ban_kinh*(0.80-0.20*i)-1.2*sin(atan(e.y,e.x)*34.0+t*9.0))/1.2;vx+=exp(-l*l);}float cung=mix(smoothstep(0.1,0.7,e.y/ban_kinh),smoothstep(0.1,-0.5,e.y/ban_kinh),smoothstep(0.40,0.62,t));o=cong(o,vec4(mix(giua,sang,0.2),0.82)*min(vx,1.0)*cung*0.85*hd);
	// vầng cam sau lưng
	vec2 c=p+vec2(0.0,cao_canh);float l=length(c),mo=ra((t-0.22)/0.24),Rv=rong_canh*0.40*(0.35+0.65*mo),tv=smoothstep(0.22,0.34,t)*(1.0-smoothstep(0.54,0.66,t));o=cong(o,vec4(mau_dia,0.72)*smoothstep(0.35,0.98,l/Rv)*(1.0-smoothstep(0.98,1.03,l/Rv))*0.85*tv*vang_cam);
	// đôi cánh: mở từ hẹp ra rộng, sải nhẹ
	vec2 ts=vec2(textureSize(vat,0));float xe=mix(0.30,1.0,mo)*(1.0+0.05*sin(t*18.0)),tc=smoothstep(0.18,0.27,t)*(1.0-smoothstep(0.52,0.64,t));vec2 q=vec2(c.x/xe,c.y-4.0-abs(c.x)*0.10*(1.0-mo)*4.0);vec4 w=ve_vat(q,vec2(rong_canh,rong_canh*ts.y/ts.x)*(1.0+0.35*(1.0-mo)*vec2(0.0,1.0)));w.rgb=mix(w.rgb,mix(giua,vec3(0.06,0.66,0.50),0.75)*w.a,0.62*smoothstep(0.30,0.52,abs(q.x)/rong_canh));o=cong(o,vec4(giua,0.5)*exp(-pow(length(c/vec2(1.5,0.8))/(rong_canh*0.34),2.0))*0.45*tc);o=tren(w*0.95*tc,o);
	// vòng lông vũ và hạt sáng nở ra
	float s=ra((t-0.52)/0.42),Rl=rong_canh*(0.30+0.28*s),tl=smoothstep(0.52,0.62,t)*(1.0-smoothstep(0.80,0.96,t)),n=min_hat(c/2.0+t*3.0),b=exp(-pow((l-Rl)/(rong_canh*0.055),2.0));o=cong(o,vec4(mix(vec3(0.44,0.66,0.72),vec3(1.0),smoothstep(0.62,0.85,n)),0.85)*b*smoothstep(0.42,0.66,n)*tl*0.95*vong_long);
	float f=0.0;for(float i=0.0;i<24.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong),z2=bam(i*4.3+5.0);float g=i*2.39996+t*0.8,u=rong_canh*(0.14+0.26*z.y+0.20*s);vec2 x=xoay(z2.x*6.28+t*3.0)*(c-vec2(cos(g),sin(g))*u);float g2=length(vec2(x.x,x.y+0.10*x.x*x.x))/(2.6+1.8*z2.y);f+=(1.0-smoothstep(0.7,1.0,length(x/vec2(3.6+1.6*z2.y,1.5))))*step(0.0,g2);}o=tren(vec4(mix(vec3(0.94,0.76,0.62),vec3(1.0),0.35),0.92)*min(f,1.0)*smoothstep(0.32,0.42,t)*(1.0-smoothstep(0.80,0.94,t))*0.9*vong_long,o);
	float x=(0.7+0.3*sin(t*20.0))*smoothstep(0.04,0.14,t)*(1.0-smoothstep(0.78,0.92,t));o=cong(o,vec4(1.0,0.78,0.52,0.7)*exp(-l*l/170.0)*0.75*x);o=cong(o,vec4(1.0,1.0,0.92,0.96)*exp(-l*l/34.0)*x);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
