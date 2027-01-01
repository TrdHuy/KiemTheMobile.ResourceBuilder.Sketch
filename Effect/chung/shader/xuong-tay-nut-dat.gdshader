shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Bàn tay xương lục từ trên cao giáng xuống, đất lõm thành đĩa nứt, khí lục phun hạt trắng rồi cả hố mờ dần.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(30.0, 100.0, 1) = 92.0; // Hố rộng
uniform float cao_tay : hint_range(20.0, 90.0, 1) = 54.0; // Tay cao
uniform float roi_cao : hint_range(60.0, 200.0, 1) = 150.0; // Rơi từ độ cao
uniform float ho_nut : hint_range(0.0, 2.0, 0.01) = 1.0; // Hố nứt
uniform float khi_phun : hint_range(0.0, 2.0, 0.01) = 1.0; // Khí phun
uniform float hat_trang : hint_range(0.0, 2.0, 0.01) = 1.0; // Hạt trắng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.01, 0.16, 0.03); // Màu đậm
uniform vec3 giua : source_color = vec3(0.10, 0.76, 0.18); // Màu chính
uniform vec3 sang : source_color = vec3(0.90, 1.0, 0.88); // Màu sáng
uniform vec3 mau_dat : source_color = vec3(0.22, 0.18, 0.16); // Màu đất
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
	vec2 p=diem(UV)-vec2(0.0,52.0),d=p/vec2(1.0,0.70);float cham=0.29,k=clamp((t-cham)/(1.0-cham),0.0,1.0),r=length(d),a=atan(d.y,d.x),R=ban_kinh*mix(0.62,1.04,ra(k*2.2)),y=r/R,n=may(p/8.0),h=min_hat(p/1.8),tat=1.0-smoothstep(0.45,1.0,k);vec4 o=vec4(0.0);
	float hd=smoothstep(cham-0.03,cham+0.06,t),v=0.0;for(float i=0.0;i<4.0;i+=1.0){float l=(y-(i==0.0?0.985:(i==1.0?0.90:(i==2.0?0.74:0.60))))*R/(i==0.0?1.6:1.1);v+=exp(-l*l)*(i<2.0?1.0:0.6);}
	o=vec4(mau_dat*(0.75+0.5*n),0.86)*(1.0-smoothstep(0.96,1.02,y))*(0.40+0.45*smoothstep(0.1,0.9,y))*0.52*hd*mix(0.35,1.0,tat)*ho_nut;o=tren(vec4(mau_dat*0.32,0.90)*min(v,1.0)*0.72*hd*tat*ho_nut,o);
	// vết nứt: gân nhiễu theo góc, loang từ tâm
	float g=a*3.2+(may(d/9.0+7.0)-0.5)*3.4,c1=abs(fract(g*0.72)-0.5)*r/(3.2*0.72)*1.0,c2=abs(may(d/12.0+vec2(33.0,4.0))-0.5)*36.0,nut=max(1.0-smoothstep(0.35,1.5,c1),(1.0-smoothstep(0.4,1.6,c2))*0.8)*(1.0-smoothstep(0.62+0.3*h,0.88+0.2*h,y));o=tren(vec4(mix(vec3(0.05,0.03,0.03),vec3(0.34,0.05,0.05),smoothstep(0.55,0.7,may(d/19.0+3.0))),0.94)*nut*0.90*hd*mix(0.25,1.0,tat)*ho_nut,o);
	// khí lục cuộn quanh hố
	float s=0.0;for(float i=0.0;i<4.0;i+=1.0){float gg=mod(a-i*1.7-t*4.0,PI2)/PI2,l=(y-0.44-0.09*sin(i*2.0))*R/(1.2+6.5*gg);s+=exp(-l*l)*smoothstep(0.35,0.92,gg)*(1.0-smoothstep(0.94,1.0,gg))*(0.4+0.8*n);}o=cong(o,vec4(giua,0.78)*min(s,1.0)*0.95*hd*tat*khi_phun);
	float ph=smoothstep(cham,cham+0.10,t)*(1.0-smoothstep(0.30,0.85,k));o=cong(o,vec4(mix(toi*1.6,giua,0.55),0.85)*exp(-dot(p,p)/(ban_kinh*ban_kinh*0.20))*(0.6+0.6*n)*ph*khi_phun);o=cong(o,vec4(sang,0.94)*exp(-dot(p,p)/(ban_kinh*ban_kinh*0.05))*ph*(1.0-smoothstep(0.12,0.40,k))*khi_phun);
	// tay giáng, sau lưng kéo cột khí và các vòng gió
	float ro=smoothstep(0.0,cham,t),cy=mix(-roi_cao,-cao_tay*0.40,ro*ro),ht=smoothstep(-0.04,0.04,t)*(1.0-smoothstep(cham+0.02,cham+0.12,t));vec2 q=p-vec2(0.0,cy);float kc=exp(-pow(q.x/(cao_tay*0.20),2.0))*smoothstep(-cao_tay*1.9,-cao_tay*0.4,q.y)*(1.0-smoothstep(-cao_tay*0.2,cao_tay*0.3,q.y));o=cong(o,vec4(mix(toi,giua,0.55),0.75)*kc*(0.6+0.6*may(q/6.0))*0.90*ht);float vg=0.0;for(float i=0.0;i<3.0;i+=1.0){vec2 u=(q+vec2(0.0,cao_tay*(0.05+0.24*i)))/vec2(1.0,0.42);float l=(length(u)-cao_tay*(0.52-0.08*i))/1.2;vg+=exp(-l*l)*smoothstep(-0.2,0.8,sin(atan(u.y,u.x)*1.0+t*20.0+i*2.0));}o=cong(o,vec4(giua,0.7)*min(vg,1.0)*0.55*ht);
	vec2 ts=vec2(textureSize(vat,0));vec4 tay=ve_vat(q,vec2(cao_tay*ts.x/ts.y,cao_tay));o=cong(o,vec4(giua,0.5)*exp(-dot(q,q)/(cao_tay*cao_tay*0.22))*0.42*ht);o=tren(tay*0.97*ht,o);
	float f=0.0;for(float i=0.0;i<96.0;i+=1.0){vec2 z=bam(i*2.3+hat_giong),z2=bam(i*4.1+4.0);float gg=i*2.39996,s2=ra(k*(1.2+z2.x));vec2 c=vec2(cos(gg),sin(gg)*0.80)*ban_kinh*0.66*pow(z.y,0.75)*s2-vec2(0.0,24.0*s2*z2.y);f+=dom(p-c,0.8+0.7*z2.x)*step(0.001,k);}o=cong(o,vec4(sang,0.95)*min(f,1.0)*(1.0-smoothstep(0.45,1.0,k))*hat_trang);COLOR=cuoi(net_chung(o,1.0,1.0,1.0))*COLOR.a;
}
