shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Gai nhọn mọc bung lên từ mặt đất thành vòng quanh điểm đặt, gốc một màu, ngọn một màu. "Còn lại" giữ mờ ở khung cuối.

group_uniforms Hinh;
uniform float so_gai : hint_range(3.0, 16.0, 1) = 11.0; // Số gai
uniform float ban_kinh : hint_range(8.0, 90.0, 1) = 26.0; // Bán kính vòng gốc
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.6; // Độ nghiêng
uniform float dai_gai : hint_range(15.0, 120.0, 1) = 56.0; // Độ dài gai
uniform float day_gai : hint_range(1.0, 14.0, 0.1) = 5.0; // Gai dày
uniform float dung_len : hint_range(0.0, 2.0, 0.01) = 0.7; // Dựng đứng
uniform float nen_khi : hint_range(0.0, 1.5, 0.01) = 0.9; // Khí trên đất
uniform float vun : hint_range(0.0, 2.0, 0.01) = 0.8; // Vụn sáng
uniform float con_lai : hint_range(0.0, 1.0, 0.01) = 0.0; // Còn lại ở khung cuối

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.05, 0.26, 0.06); // Màu đậm
uniform vec3 giua : source_color = vec3(0.26, 0.78, 0.24); // Màu chính
uniform vec3 sang : source_color = vec3(0.88, 1.0, 0.72); // Màu sáng
uniform vec3 mau_goc : source_color = vec3(0.92, 0.46, 0.08); // Màu gốc gai
group_uniforms;

// lớp khí mềm: trong, chỉ chỗ đậm nhất mới ngả sang màu sáng
vec4 mem(float e,vec3 a_,vec3 b_,vec3 c_,float duc){float a=smoothstep(0.0,mep_mem+0.35,e)*duc;vec3 c=mix(mix(a_,b_,smoothstep(0.02,0.42,e)),c_,smoothstep(0.62,1.30,e)*0.85);return vec4(c*a,a*0.80);}
void fragment(){
	vec2 p=diem(UV),d=p/vec2(1.0,nghieng);float r=length(d),R=ban_kinh,env=muot(0.0,0.10,t)*mix(1.0,con_lai,muot(0.55,0.98,t));vec4 o=vec4(0.0);
	float n=texture(nhieu,d*0.011+vec2(hat_giong,t*0.12)).r*0.6+texture(nhieu,d*0.026-vec2(t*0.1,0.3)).r*0.4,Rn=R*1.9*(0.5+0.5*ra(t/0.4));
	o=mem((1.0-smoothstep(Rn*0.2,Rn,r+(n-0.5)*Rn*0.5))*(0.4+0.8*n)*nen_khi,toi,mix(toi,giua,0.6),giua,0.70);
	float s0=R*(0.8+1.5*ra(t/0.6)),sb=(r-s0)/(R*0.13);o=tren(mem(exp(-sb*sb)*(1.0-muot(0.25,0.65,t))*nen_khi*0.9,toi,giua,sang,0.6),o);
	// i tăng dần thì gai đi từ phía sau ra phía trước
	for(float i=0.0;i<16.0;i+=1.0){if(i>=so_gai)break;
		vec2 z=bam(i*3.7+hat_giong*3.0+1.0),z2=bam(i*5.9+4.0);float ben=mod(i,2.0)*2.0-1.0,g=-1.5708+ben*(i+0.6+0.5*(z.x-0.5))/so_gai*3.1416;vec2 c=vec2(cos(g),sin(g)*nghieng)*R*(0.72+0.3*z2.x),u=normalize(vec2(cos(g)*1.05,sin(g)*nghieng-dung_len));
		float moc=ra((t-0.02-0.10*z2.y)/0.24),L=dai_gai*(0.55+0.5*z.y)*max(moc,0.01),x=dot(p-c,u),y=dot(p-c,vec2(-u.y,u.x)),h=clamp(x/L,0.0,1.0);y-=sin(h*1.9)*L*0.05*ben;float w=day_gai*(0.75+0.4*z.y)*pow(1.0-h,0.9)*min(moc*1.5,1.0);
		float a=(1.0-smoothstep(w-0.6,w+0.7,abs(y)))*smoothstep(-1.5,1.0,x)*step(x,L)*step(0.01,moc),kh=clamp(0.5+y*sign(u.x+0.001)/(w*2.0+0.01),0.0,1.0),qg=exp(-y*y/(w*w*2.0+14.0))*step(-3.0,x)*step(x,L*1.02)*moc;
		o=tren(mem(qg*0.55,toi,giua,sang,0.45),o);
		vec3 m=mix(mau_goc,giua,smoothstep(0.10,0.55,h));vec3 cc=mix(mix(m*0.45,m,smoothstep(0.15,0.55,kh)),mix(m,sang,0.75),smoothstep(0.60,0.92,kh)*0.8+smoothstep(0.6,1.0,h)*0.35);o=tren(vec4(cc*a,a*0.90),o);
		float f=exp(-pow((x-1.0)/(day_gai*0.9),2.0)-y*y/(day_gai*day_gai*2.2))*moc;o=tren(mem(f*0.75*(0.5+n),toi,mix(toi,giua,0.7),giua,0.7),o);}
	if(vun>0.0){float s=0.0;for(float i=0.0;i<22.0;i+=1.0){vec2 z=bam(i*2.9+hat_giong*11.0),z2=bam(i*4.3+6.0);float g=z.x*PI2,k=ra(t/0.8);vec2 c=vec2(cos(g),sin(g)*nghieng)*R*(0.7+1.6*z.y*k)-vec2(0.0,(20.0+50.0*z2.y)*k*(1.3-k));s+=dom(p-c,1.0+1.3*z2.x)*(1.0-muot(0.45+0.3*z2.y,1.0,t));}s=min(s*vun,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.35)*s,s*0.7));}
	COLOR=cuoi(o*env)*COLOR.a;
}
