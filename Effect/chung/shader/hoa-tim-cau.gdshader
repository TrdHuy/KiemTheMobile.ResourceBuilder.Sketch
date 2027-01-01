shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Giọt pha lê vươn lên thành bông hoa khí tím, trên miệng hoa tụ quả cầu cầu vồng bung tia, rồi vỡ thành khói.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 80.0, 1) = 52.0; // Quả cầu rộng
uniform float cao_cau : hint_range(20.0, 130.0, 1) = 86.0; // Quả cầu cao
uniform float dai_hoa : hint_range(0.0, 2.0, 0.01) = 1.0; // Đài hoa
uniform float khi_tim : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí tím
uniform float tia_kim : hint_range(0.0, 2.0, 0.01) = 1.0; // Tia kim
uniform float cau_vong : hint_range(0.0, 2.0, 0.01) = 1.0; // Viền cầu vồng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.44, 0.06, 0.74); // Màu đậm
uniform vec3 giua : source_color = vec3(0.92, 0.12, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(1.0, 0.92, 1.0); // Màu sáng
uniform vec3 mau_lanh : source_color = vec3(0.34, 0.36, 1.0); // Màu lạnh
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,84.0);float n=may(p/11.0+vec2(0.0,t*5.0)),n2=may(p/8.0+vec2(0.0,t*6.0)),tat=1.0-smoothstep(0.82,1.0,t),moc=ra(t/0.42);vec4 o=vec4(0.0);
	// khí tím dưới chân, lởm chởm như cánh hoa
	vec2 d=p/vec2(1.0,0.50);float r=length(d),a=atan(p.y,p.x),gai=o_bam(vec2(floor(a*9.0)+60.0,1.0)),Rk=ban_kinh*(0.55+0.72*smoothstep(0.20,0.60,t)),e=length(p/vec2(1.0,0.62+0.42*step(p.y,0.0)*smoothstep(0.35,0.6,t)))/(Rk*(0.74+0.36*gai))+(0.5-n2)*0.6;
	float k=(1.0-smoothstep(0.42,1.0,e))*mix(0.35,1.0,smoothstep(0.25,0.52,t))*tat;o=vec4(mix(toi,mix(giua,mau_lanh,smoothstep(0.52,0.72,n)*0.7),smoothstep(0.35,0.62,n2)),0.80)*k*0.88*khi_tim;
	// đài hoa: ống pha lê loe ở miệng
	float H=cao_cau*0.86*moc,y=clamp(-p.y/max(H,1.0),0.0,1.0),W=mix(10.0,13.0,y)+22.0*pow(y,2.2)*smoothstep(0.30,0.52,t)+7.0*sin(y*3.1416)*smoothstep(0.32,0.5,t)*2.0,x=abs(p.x)/W,td=smoothstep(-0.02,0.06,t)*(1.0-smoothstep(0.56,0.74,t))*step(-H,p.y)*smoothstep(7.0,2.0,p.y-5.0*sqrt(max(1.0-x*x,0.0)))*dai_hoa;
	o=cong(o,vec4(mix(mau_lanh,vec3(0.86,0.90,1.0),0.45),0.6)*(1.0-smoothstep(0.92,1.04,x))*(0.20+0.55*pow(min(x,1.0),4.0)+0.22*smoothstep(0.5,0.7,min_hat(vec2(p.x/2.2,p.y/14.0))))*td);
	o=cong(o,vec4(mix(giua,sang,0.5),0.85)*exp(-pow((x-0.97)*W/1.2,2.0))*0.86*td);vec2 mg=(p+vec2(0.0,H))/vec2(1.0,0.42);float vm=exp(-pow((length(mg)-W)/1.8,2.0));vec3 cv=0.55+0.45*cos(PI2*(atan(mg.y,mg.x)/PI2+t+vec3(0.0,0.33,0.67)));o=cong(o,vec4(mix(cv,vec3(1.0),0.45),0.85)*vm*0.92*smoothstep(-0.02,0.05,t)*(1.0-smoothstep(0.46,0.60,t))*cau_vong);
	// quả cầu trên miệng hoa
	vec2 q=p+vec2(0.0,cao_cau);float l=length(q),s=clamp((t-0.36)/0.34,0.0,1.0),R=ban_kinh*(0.34+0.62*ra(s)),tc=smoothstep(0.34,0.44,t),nc=may(q/9.0-vec2(t*3.0,0.0)),kc=(1.0-smoothstep(0.35,1.0,l/R+(0.5-nc)*0.55));o=tren(vec4(mix(toi,mix(giua,mau_lanh,smoothstep(0.55,0.72,nc)*0.55),smoothstep(0.30,0.62,nc+0.25*(1.0-l/R))),0.84)*kc*tc*(1.0-smoothstep(0.70,0.90,t))*0.90*khi_tim,o);
	float ag=atan(q.y,q.x),vb=exp(-pow((l-R*1.02)/(1.2+2.4*max(cos(ag+2.4),0.0)),2.0))*(0.30+0.70*max(cos(ag+2.4),0.0)+0.5*max(cos(ag-0.6),0.0));vec3 c2=0.6+0.4*cos(PI2*(ag/PI2*1.0+vec3(0.0,0.33,0.67)));o=cong(o,vec4(mix(c2,vec3(1.0),0.55),0.88)*vb*0.92*smoothstep(0.48,0.60,t)*tat*cau_vong);
	float w=0.0;for(float i=0.0;i<2.0;i+=1.0){vec2 u=xoay(0.5-i*1.2)*q/vec2(1.0,0.36);w+=exp(-pow((length(u)-R*0.92)/1.8,2.0))*smoothstep(-0.3,0.8,sin(atan(u.y,u.x)+t*8.0+i));}o=cong(o,vec4(sang,0.88)*min(w,1.0)*tc*(1.0-smoothstep(0.58,0.70,t))*cau_vong);
	float f=0.0;for(float i=0.0;i<26.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong);float g=(i+z.x*0.8)/26.0*PI2,L=ban_kinh*(0.60+0.85*z.y*z.y),u=dot(q,vec2(cos(g),sin(g))),ww=abs(dot(q,vec2(-sin(g),cos(g))));f=max(f,(1.0-smoothstep(0.0,0.9*(1.0-u/L)+0.25,ww))*step(0.0,u)*step(u,L)*(1.0-0.5*u/L));}
	o=cong(o,vec4(sang,0.85)*(f*0.80+exp(-l*l/40.0))*smoothstep(0.50,0.58,t)*(1.0-smoothstep(0.70,0.82,t))*tia_kim);
	float h=0.0;for(float i=0.0;i<24.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong),z2=bam(i*4.7+4.0);h+=dom(p-vec2((z.x-0.5)*ban_kinh*2.1,6.0-26.0*z.y),0.9+1.4*z2.x)*step(0.3,fract(z2.y+t*3.0));}o=cong(o,vec4(mix(mau_lanh,vec3(1.0),0.6),0.88)*min(h,1.0)*0.88*tat*dai_hoa);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
