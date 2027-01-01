shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Cột sáng nhọn cắm xuống, mạng sét trắng tỏa trên đám cỏ khói xanh, cột khí lam đẩy cụm khói hình nấm bay lên.
group_uniforms Hinh;
uniform float ban_kinh : hint_range(20.0, 100.0, 1) = 70.0; // Khói đất rộng
uniform float cao_nam : hint_range(20.0, 130.0, 1) = 72.0; // Nấm cao
uniform float khoi_dat : hint_range(0.0, 2.0, 0.01) = 1.0; // Khói đất
uniform float mang_set : hint_range(0.0, 2.0, 0.01) = 1.0; // Mạng sét
uniform float nam : hint_range(0.0, 2.0, 0.01) = 1.0; // Nấm khói
uniform float cot : hint_range(0.0, 2.0, 0.01) = 1.0; // Cột sáng đầu

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.02, 0.32, 0.08); // Màu đậm
uniform vec3 giua : source_color = vec3(0.24, 0.66, 0.08); // Màu chính
uniform vec3 sang : source_color = vec3(0.86, 1.0, 0.90); // Màu sáng
uniform vec3 mau_lam : source_color = vec3(0.10, 0.62, 0.48); // Màu cột khí
group_uniforms;

// nhiễu băm mịn, không lặp lại thành lưới như ảnh nhiễu ở tần số cao
float o_bam(vec2 i){ivec2 k=ivec2(i)+8192;return float(xao(uint(k.x)*73856093u^uint(k.y)*19349663u)&65535u)/65535.0;}
float min_hat(vec2 p){vec2 i=floor(p),f=p-i;f=f*f*(3.0-2.0*f);return mix(mix(o_bam(i),o_bam(i+vec2(1.0,0.0)),f.x),mix(o_bam(i+vec2(0.0,1.0)),o_bam(i+vec2(1.0,1.0)),f.x),f.y);}
float may(vec2 p){return min_hat(p)*0.55+min_hat(p*2.1+17.0)*0.30+min_hat(p*4.3+5.0)*0.15;}

void fragment(){
	vec2 p=diem(UV)-vec2(0.0,46.0);float n=may(p/10.0+vec2(0.0,t*1.5)),n2=may(p/4.6),s=ra((t-0.08)/0.34);vec4 o=vec4(0.0);
	vec2 d=p/vec2(1.0,0.56);float r=length(d),R=ban_kinh*(0.40+0.72*s),tk=smoothstep(0.10,0.24,t)*(1.0-smoothstep(0.66,0.96,t));o=vec4(mix(toi,mix(giua,vec3(0.06,0.58,0.16),0.6),smoothstep(0.42,0.70,n2)),0.80)*(1.0-smoothstep(0.35,1.0,r/R+(0.5-n)*1.1+(0.5-n2)*0.5))*0.92*tk*khoi_dat;
	// cột khí lam và nấm
	float tn=smoothstep(0.18,0.30,t),bay=ra((t-0.16)/0.70),Y=-cao_nam*(0.50+0.62*bay);vec2 q=p-vec2(0.0,Y);float Rn=ban_kinh*(0.36+0.42*bay);o=cong(o,vec4(mix(mau_lam,vec3(0.60,1.0,0.86),0.25*n2),0.78)*exp(-pow(p.x/(12.0+5.0*smoothstep(0.0,Y,p.y)),2.0))*smoothstep(Y-6.0,Y+16.0,p.y)*(1.0-smoothstep(-12.0,8.0,p.y))*0.88*tn*(1.0-smoothstep(0.38,0.58,t))*nam);
	float b=0.0,h=0.0;for(float i=0.0;i<8.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong);float g=i*2.4,rb=Rn*(0.46+0.20*z.x);vec2 c=vec2(cos(g),sin(g)*0.78)*Rn*(i<1.0?0.0:0.50);float l=length(q-c)/rb+(n-0.5)*0.45,m=1.0-smoothstep(0.72,1.02,l);h=mix(h,clamp(0.62-0.40*dot((q-c)/rb,vec2(0.3,0.8))+(z.y-0.5)*0.25,0.0,1.0),m);b=max(b,m);}
	o=tren(vec4(mix(toi*1.1,giua*1.02,clamp(h*0.80+0.45*(n2-0.4),0.0,1.0)),0.90)*b*mix(0.86,0.66,t)*tn*(1.0-smoothstep(0.72,0.99,t))*nam,o);
	// mạng sét: tia gấp khúc phân nhánh, dẹt theo mặt đất
	float f=0.0;for(float i=0.0;i<15.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong);float g=(i+z.x*0.8)/15.0*PI2,L=ban_kinh*(0.45+0.45*z.y)*s;vec2 e=vec2(cos(g),sin(g)),m=vec2(-e.y,e.x);vec2 u=p/vec2(1.0,0.68);float x=dot(u,e),y=dot(u,m);if(x<0.0||x>L)continue;float k=x/max(L,1.0),bu=(min_hat(vec2(x/6.0+i*17.0,floor(t*6.0)*0.0+3.0))-0.5)*13.0*smoothstep(0.0,0.25,k),w=1.5*(1.0-k)+0.35;f=max(f,1.0-smoothstep(w*0.5,w+0.7,abs(y-bu)));if(k>0.35){float kk=(k-0.35)/0.65;f=max(f,0.75*(1.0-smoothstep(0.3,1.1,abs(y-bu-(z.y<0.5?-1.0:1.0)*kk*L*0.24-(min_hat(vec2(x/4.0,i*9.0))-0.5)*6.0*kk))));}}
	float nhay=0.70+0.30*sin(floor(t*12.0)*2.7);o=cong(o,vec4(mix(giua,sang,0.4),0.5)*exp(-dot(d,d)/(ban_kinh*ban_kinh*0.16))*0.42*tk*mang_set);o=cong(o,vec4(mix(sang,vec3(1.0),0.3),0.92)*f*nhay*smoothstep(0.08,0.16,t)*(1.0-smoothstep(0.48,0.92,t))*mang_set);
	// cột sáng nhọn lúc đầu
	float y=clamp(-(p.y-6.0)/150.0,0.0,1.0),w=13.0*pow(1.0-y,2.2)*smoothstep(-6.0,14.0,8.0-p.y)+0.6,so=min_hat(vec2(p.x/1.7,p.y/28.0)),c=exp(-pow(p.x/w,2.0))*step(p.y,9.0)*(1.0-smoothstep(0.86,1.0,y));o=cong(o,vec4(mix(mau_lam,vec3(1.0),smoothstep(0.25,0.75,c*(1.0-y)*(0.6+0.8*so))),0.92)*c*(0.45+0.75*so)*(1.0-smoothstep(0.06,0.15,t))*cot);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
