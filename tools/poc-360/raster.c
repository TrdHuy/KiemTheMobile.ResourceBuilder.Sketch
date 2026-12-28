#include <math.h>
#include <string.h>
#include <stdint.h>
/* z-buffer: p = n*3 (x,y,depth px), t = m*3, sel mask per tri; id out = tri index or -1, bary out 2 floats */
void raster(const float*p,const int32_t*t,const uint8_t*sel,int m,int w,int h,int32_t*id,float*z,float*bc){
  for(int i=0;i<w*h;i++){id[i]=-1;z[i]=1e30f;}
  for(int k=0;k<m;k++){ if(!sel[k])continue;
    const float*a=p+3*t[3*k],*b=p+3*t[3*k+1],*c=p+3*t[3*k+2];
    float D=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]); if(fabsf(D)<1e-9f)continue;
    int x0=floorf(fminf(a[0],fminf(b[0],c[0]))-.5f),x1=ceilf(fmaxf(a[0],fmaxf(b[0],c[0]))-.5f);
    int y0=floorf(fminf(a[1],fminf(b[1],c[1]))-.5f),y1=ceilf(fmaxf(a[1],fmaxf(b[1],c[1]))-.5f);
    if(x0<0)x0=0; if(y0<0)y0=0; if(x1>=w)x1=w-1; if(y1>=h)y1=h-1;
    for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){
      float px=x+.5f-a[0],py=y+.5f-a[1];
      float u=(px*(c[1]-a[1])-(c[0]-a[0])*py)/D, v=((b[0]-a[0])*py-px*(b[1]-a[1]))/D;
      if(u<-1e-5f||v<-1e-5f||u+v>1.00001f)continue;
      float d=a[2]+u*(b[2]-a[2])+v*(c[2]-a[2]); int i=y*w+x;
      if(d<z[i]){z[i]=d;id[i]=k;bc[2*i]=u;bc[2*i+1]=v;}
    }}
}
/* vẽ lưới 2D theo thứ tự tam giác: dst n*2, src n*2 (px ảnh nguồn), ảnh premultiplied float RGBA, lọc bilinear, trộn over */
void warp(const float*dst,const float*src,const int32_t*t,int m,const float*im,int sw,int sh,float*out,int w,int h){
  memset(out,0,sizeof(float)*4*w*h);
  for(int k=0;k<m;k++){
    const float*a=dst+2*t[3*k],*b=dst+2*t[3*k+1],*c=dst+2*t[3*k+2],*A=src+2*t[3*k],*B=src+2*t[3*k+1],*C=src+2*t[3*k+2];
    float D=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1]); if(fabsf(D)<1e-6f)continue;
    int x0=floorf(fminf(a[0],fminf(b[0],c[0]))-.5f),x1=ceilf(fmaxf(a[0],fmaxf(b[0],c[0]))-.5f);
    int y0=floorf(fminf(a[1],fminf(b[1],c[1]))-.5f),y1=ceilf(fmaxf(a[1],fmaxf(b[1],c[1]))-.5f);
    if(x0<0)x0=0; if(y0<0)y0=0; if(x1>=w)x1=w-1; if(y1>=h)y1=h-1;
    float su=D>0?1:-1; int tl[3]; const float*q[4]={b,c,a,b}; /* cạnh đối diện u:(c,a) v:(a,b) w:(b,c) */
    const float*e[3][2]={{c,a},{a,b},{b,c}};
    for(int j=0;j<3;j++){float dx=(e[j][1][0]-e[j][0][0])*su,dy=(e[j][1][1]-e[j][0][1])*su; tl[j]=dy<0||(dy==0&&dx>0);} (void)q;
    for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){
      float px=x+.5f-a[0],py=y+.5f-a[1];
      float u=(px*(c[1]-a[1])-(c[0]-a[0])*py)/D,v=((b[0]-a[0])*py-px*(b[1]-a[1]))/D,r=1-u-v;
      if(u<0||v<0||r<0||(u==0&&!tl[0])||(v==0&&!tl[1])||(r==0&&!tl[2]))continue;
      float sx=A[0]*r+B[0]*u+C[0]*v-.5f,sy=A[1]*r+B[1]*u+C[1]*v-.5f; int ix=floorf(sx),iy=floorf(sy);float fx=sx-ix,fy=sy-iy,s[4]={0,0,0,0};
      for(int j=0;j<2;j++)for(int i=0;i<2;i++){int X=ix+i,Y=iy+j;if(X<0||Y<0||X>=sw||Y>=sh)continue;float g=(i?fx:1-fx)*(j?fy:1-fy);const float*z=im+4*(Y*sw+X);for(int o=0;o<4;o++)s[o]+=g*z[o];}
      float*o=out+4*(y*w+x);for(int i=0;i<4;i++)o[i]=s[i]+o[i]*(1-s[3]);
    }}
}
