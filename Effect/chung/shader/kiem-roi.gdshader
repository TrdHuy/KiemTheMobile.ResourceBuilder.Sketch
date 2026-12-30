shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
#include "chung.gdshaderinc"
// Kiếm dựng đứng: rơi xuống đất rồi vỡ thành vụn sáng, hoặc dàn thành vòng quanh người có tường khí.
uniform sampler2D vat : filter_linear, repeat_disable;

group_uniforms Hinh;
uniform float dai_kiem : hint_range(20.0, 120.0, 1) = 50.0; // Độ dài kiếm
uniform float so_kiem : hint_range(3.0, 16.0, 1) = 8.0; // Số kiếm
uniform float ban_kinh : hint_range(10.0, 130.0, 1) = 44.0; // Bán kính
uniform float nghieng : hint_range(0.3, 1.0, 0.01) = 0.55; // Độ nghiêng
uniform float cao_roi : hint_range(0.0, 200.0, 1) = 130.0; // Độ cao rơi
uniform float trong_long : hint_range(0.0, 1.0, 0.01) = 0.7; // Rải vào trong vòng
uniform float dan_vong : hint_range(0.0, 1.0, 1) = 0.0; // Dàn vòng
uniform float tuong_khi : hint_range(0.0, 1.5, 0.01) = 0.0; // Tường khí
uniform float dat_no : hint_range(0.0, 2.0, 0.01) = 1.0; // Sóng mặt đất
uniform float vun : hint_range(0.0, 2.0, 0.01) = 1.0; // Vụn sáng

group_uniforms Mau;
uniform vec3 toi : source_color = vec3(0.08, 0.22, 0.66); // Màu đậm
uniform vec3 giua : source_color = vec3(0.20, 0.62, 0.96); // Màu chính
uniform vec3 sang : source_color = vec3(0.76, 0.95, 1.0); // Màu sáng
group_uniforms;

// khuôn kiếm nằm ngang, mũi quay sang trái; q tính theo hướng mũi: x dọc thân, y ngang
vec2 doc_kiem(vec2 q,float dai_){vec2 c=vec2(textureSize(vat,0)),u=vec2(-q.x,q.y)*(c.x*0.89/dai_)/c+0.5;if(u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0)return vec2(0.0);return texture(vat,u).rg;}
vec4 ve_kiem(vec2 q,float dai_,float them){
	vec2 h=doc_kiem(q,dai_);float w=clamp(fwidth(h.g)*0.9,0.02,0.25),a=smoothstep(0.5-w,0.5+w,h.g),bo=smoothstep(0.5-w*3.2,0.5-w*1.6,h.g)*dam()*0.75;
	vec4 o=vec4(mix(tong(0.22+0.72*h.r,toi,giua,sang),vec3(1.0),0.25*smoothstep(0.55,0.95,h.r)+them)*a,a*0.96);
	return tren(o,vec4(toi*0.55*bo,bo));
}

void fragment(){
	vec2 p=diem(UV);float R=ban_kinh*mix(1.0,mix(0.25,1.0,ra(t/0.45)),dan_vong);vec4 o=vec4(0.0),truoc=vec4(0.0);
	vec2 q=p/vec2(1.0,nghieng);float r=length(q),g=atan(q.y,q.x);
	// mặt đất: vòng sóng và quầng sáng lúc kiếm chạm
	float nh=texture(nhieu,q*0.010+hat_giong).r,sr=R*mix(0.6,1.55,ra((t-0.25)/0.5)),sg=exp(-pow((r-sr)/(R*0.17),2.0))*(0.5+0.9*nh)*muot(0.22,0.34,t)*(1.0-muot(0.50,0.90,t));
	o=quang((sg*0.9+exp(-r*r/(R*R*0.75))*0.65*muot(0.15,0.38,t)*(1.0-muot(0.55,0.95,t)))*dat_no,toi,giua,sang,0.55);
	if(tuong_khi>0.0){float hi=bien(0.30,0.72)*muot(0.25,0.50,t);for(float i=0.0;i<5.0;i+=1.0){
			vec2 u=(p+vec2(0.0,i*dai_kiem*0.23-dai_kiem*0.15))/vec2(1.0,nghieng);float Rk=R*(1.05+0.03*sin(i*2.0+t*8.0)),n2=texture(nhieu,vec2(atan(u.y,u.x)*0.4775+t*(0.5+0.2*i),i*0.23)).r;
			vec4 v=net_sang(abs(bat_giac(xoay(t*0.9+i*0.10)*u,Rk)),0.7+1.3*n2,toi,giua,sang,1.0)*(0.25+0.75*smoothstep(0.35,0.65,n2))*hi*tuong_khi*0.8;if(u.y<0.0)o=tren(v,o);else truoc=tren(v,truoc);}}
	for(float i=0.0;i<16.0;i+=1.0){if(i>=so_kiem)break;
		vec2 z=bam(i*5.3+hat_giong*3.0),z2=bam(i*2.2+8.0);float gg=(i+0.5+(z.x-0.5)*0.5*(1.0-dan_vong))/so_kiem*PI2+t*0.9*dan_vong,xa=mix(1.0,sqrt(z.y),trong_long);
		vec2 c=vec2(cos(gg),sin(gg)*nghieng)*R*xa;float tre=z2.x*0.26*(1.0-dan_vong),s=clamp((t-tre)/0.26,0.0,1.0),roi=(1.0-s*s)*cao_roi*(1.0-dan_vong);
		float hien=muot(tre,tre+0.07,t)*(1.0-muot(mix(0.50,0.66,dan_vong)+z2.y*0.12,mix(0.70,0.92,dan_vong)+z2.y*0.10,t));if(hien<=0.0)continue;
		vec2 e=p-c+vec2(0.0,roi+dai_kiem*0.5*(1.0-0.12*s*(1.0-dan_vong)));vec2 k=vec2(e.y,e.x);
		float an=mix(1.0-smoothstep(-1.0,1.5,p.y-c.y),1.0,step(0.5,dan_vong)+(1.0-step(1.0,s)));   // phần cắm xuống đất bị che
		float ve=exp(-pow(e.x/(dai_kiem*0.075),2.0))*smoothstep(-1.35,-0.2,k.x/dai_kiem)*(1.0-smoothstep(0.35,0.55,k.x/dai_kiem));
		vec4 v=tren(ve_kiem(k,dai_kiem,0.35*exp(-pow((s-1.0)*5.0,2.0))*step(s,0.999)),quang(ve*0.62,toi,giua,sang,0.55))*hien*min(an,1.0);
		if(sin(gg)>0.0)truoc=tren(v,truoc);else o=tren(v,o);}
	o=tren(truoc,o);
	if(vun>0.0){float s=0.0;for(float i=0.0;i<30.0;i+=1.0){vec2 z=bam(i*3.3+hat_giong*7.0),z2=bam(i*1.3+2.0);float gg=z.x*PI2,v=clamp((t-0.38-0.15*z2.x)/0.5,0.0,1.0);s+=dom(p-vec2(cos(gg),sin(gg)*nghieng)*R*(0.25+0.85*z.y)*(1.0+0.25*v)+vec2(0.0,v*(10.0+34.0*z2.y)),1.1+1.3*z2.y)*sin(v*3.1416);}
		s=min(s*vun,1.0);o=cong(o,vec4(mix(sang,vec3(1.0),0.3)*s,s*0.6));}
	COLOR=cuoi(o*(1.0-muot(0.90,1.0,t)))*COLOR.a;
}
