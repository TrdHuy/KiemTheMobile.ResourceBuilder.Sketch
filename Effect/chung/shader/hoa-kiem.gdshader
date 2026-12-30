shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Hoa kiếm trên mặt đất: lõi pha lê bật lên, kiếm khí tỏa ra mọi phía theo vòng bầu dục, hai vòng sóng khác màu.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float ban_kinh : hint_range(60.0, 240.0, 1) = 200.0; // Bán kính
uniform float nghieng : hint_range(0.4, 1.0, 0.01) = 0.7; // Độ nghiêng
uniform float so_kiem : hint_range(6.0, 20.0, 1) = 14.0; // Số kiếm
uniform float dai_kiem : hint_range(30.0, 120.0, 1) = 76.0; // Độ dài kiếm
uniform float vong_song : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng sóng ngoài
uniform float vong_trong : hint_range(0.0, 2.0, 0.01) = 1.0; // Vòng sóng trong
uniform float nen_khi : hint_range(0.0, 2.0, 0.01) = 0.8; // Khí trên mặt đất
uniform float loi_pha_le : hint_range(0.0, 1.5, 0.01) = 1.0; // Lõi pha lê
uniform float bui_sang : hint_range(0.0, 2.0, 0.01) = 1.0; // Bụi sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.22, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.62, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 0.95, 1.0); // Màu sáng
group_uniforms;

uniform vec3 mau_hai : source_color = vec3(0.86, 0.36, 0.96); // Màu vòng trong

// khuôn kiếm nằm ngang, mũi quay sang trái; q tính theo hướng mũi: x dọc thân, y ngang
vec2 doc_kiem(vec2 q,float dai_){vec2 c=vec2(textureSize(vat,0)),u=vec2(-q.x,q.y)*(c.x*0.89/dai_)/c+0.5;if(u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0)return vec2(0.0);return texture(vat,u).rg;}
vec4 ve_kiem(vec2 q,float dai_,float them){
	vec2 h=doc_kiem(q,dai_);float w=clamp(fwidth(h.g)*0.9,0.02,0.25),a=smoothstep(0.5-w,0.5+w,h.g),bo=smoothstep(0.5-w*3.2,0.5-w*1.6,h.g)*dam()*0.75;
	vec4 o=vec4(mix(tong(0.22+0.72*h.r,toi,giua,sang),vec3(1.0),0.25*smoothstep(0.55,0.95,h.r)+them)*a,a*0.96);
	return tren(o,vec4(toi*0.55*bo,bo));
}

void fragment(){
	vec2 p=diem(UV),q=p/vec2(1.0,nghieng);float r=length(q),R=ban_kinh,no=ra(t/0.5),tat=1.0-muot(0.62,0.96,t);vec4 o=vec4(0.0);
	float n=texture(nhieu,q*0.0042+vec2(hat_giong,-t*0.15)).r,n2=texture(nhieu,vec2(atan(q.y,q.x)*0.4775,r*0.0022-t*0.5)).r;
	float Rn=R*(0.40+0.52*no),mat=(1.0-smoothstep(Rn*0.55,Rn,r+(n-0.5)*R*0.28))*(0.40+0.75*n);o=lop(clamp(mat,0.0,1.0)*nen_khi*0.80,toi,giua,sang,0.42)*tat;
	float a1=(r-R*0.94*no)/(R*0.055),a2=(r-R*0.52*ra(t/0.65))/(R*0.075);
	o=tren(lop(exp(-a1*a1)*(0.62+0.7*n2)*vong_song,toi,giua,sang,0.80)*tat,o);
	o=tren(lop(exp(-a2*a2)*(0.62+0.7*n2)*vong_trong,mau_hai*0.45,mau_hai,mix(mau_hai,vec3(1.0),0.7),0.72)*(1.0-muot(0.38,0.72,t)),o);
	// kiếm khí tỏa ra, thanh phía trước vẽ sau
	for(float j=0.0;j<20.0;j+=1.0){if(j>=so_kiem)break;
		float k=floor(j*0.5),d=mod(j,2.0),g=-PI2*0.25+(d<0.5?1.0:-1.0)*(k+0.5)/so_kiem*PI2;vec2 z=bam(j*3.7+hat_giong);
		float s=clamp((t-0.05-0.10*z.x)/0.62,0.0,1.0),xa=R*mix(0.16,0.80,ra(s));if(s<=0.0)continue;
		vec2 v=vec2(cos(g),sin(g)*nghieng),c=v*xa;float L=dai_kiem*(0.62+0.38*length(v));v=normalize(v);vec2 m=vec2(-v.y,v.x);if(m.y<0.0)m=-m;vec2 e=vec2(dot(p-c,v),dot(p-c,m));
		float hien=muot(0.0,0.12,s)*(1.0-muot(0.72,1.0,s)),ve=exp(-pow(e.y/(L*0.055),2.0))*smoothstep(-1.5,-0.3,e.x/L)*(1.0-smoothstep(0.30,0.55,e.x/L));
		o=tren(quang(ve*0.72,toi,giua,sang,0.62)*hien,o);o=tren(ve_kiem(e,L,0.25*(1.0-s))*hien,o);}
	// lõi pha lê: năm cánh nhọn bật lên từ tâm
	if(loi_pha_le>0.0){float len=R*0.62*ra(t/0.22)*(1.0-0.35*muot(0.35,0.9,t)),hien=min(loi_pha_le,1.0)*(1.0-muot(0.62,0.90,t));
		float qg=exp(-dot(p+vec2(0.0,len*0.25),p+vec2(0.0,len*0.25))/(R*R*0.05))*0.85;o=tren(vec4(mix(giua,sang,0.6)*qg,qg*0.55)*hien,o);
		for(float i=0.0;i<5.0;i+=1.0){float b=(i<2.0?i*4.0:(i<4.0?i*2.0-3.0:2.0)),g=(b-2.0)*0.46;vec2 u=xoay(-g)*(p-vec2(0.0,R*0.05));float h=-u.y/(len*(b==2.0?1.0:0.72)),w=R*0.075*(h<0.28?h/0.28:(1.0-h)/0.72),dn=abs(u.x)-w;
			float a=(1.0-smoothstep(-0.7,0.7,dn))*step(0.0,h)*step(h,1.0),bo=(1.0-smoothstep(0.6,2.0,dn))*step(0.0,h)*step(h,1.0)*dam()*0.6;o=tren(vec4(toi*0.6*bo,bo)*hien,o);
			o=tren(vec4(mix(mix(giua,sang,0.35),vec3(1.0),(u.x>0.0?0.80:0.15)*(0.55+0.45*h))*a,a*0.95)*hien,o);}}
	if(bui_sang>0.0){float s=0.0;for(float i=0.0;i<34.0;i+=1.0){vec2 z=bam(i*2.7+hat_giong*3.0),z2=bam(i*4.9+1.0);float g=z.x*PI2,v=clamp((t-0.10-0.2*z2.x)/0.6,0.0,1.0);s+=dom(p-vec2(cos(g),sin(g)*nghieng)*R*(0.20+0.70*z.y)*(0.8+0.25*v)+vec2(0.0,v*40.0*z2.y),1.3+1.8*z2.x)*sin(v*3.1416);}
		s=min(s*bui_sang,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.4)*s,s*0.65));}
	COLOR=cuoi(o*muot(-0.05,0.05,t))*COLOR.a;
}
