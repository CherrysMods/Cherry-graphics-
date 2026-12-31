// Cherry Graphics - live update (optional extra).
// Lets the menu change shaders while Dirt Town is running.
//
// How it gets in: the game's graphics library (SDL) looks for an optional file called
// WinPixEventRuntime.dll when it starts. This has that name. It replaces nothing.
//
// What it does:
//   1. Watches the game build its drawing steps ("pipelines") and remembers the ones that use a
//      shader Cherry Graphics changes.
//   2. Waits for the menu to write "Cherry Graphics\live.txt", a list of which shader file to use.
//   3. Builds the same drawing step again with the new shader file, in the background.
//   4. Swaps it in when the game asks for the old one.
//
// It reads and writes only inside the "Cherry Graphics" folder. It does not go online, read keys,
// or look at anything in the game other than its drawing steps.
// If the game closes badly while this is starting, it turns itself off the next time.
//
// Uses MinHook by Tsuda Kageyu (BSD license, see MinHook LICENSE.txt).
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <d3d12.h>
#include <atomic>
#include <cstdio>
#include <cstring>
#include <cstdint>
#include <map>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>
#include "MinHook.h"

typedef std::vector<unsigned char> Bytes;
struct Print { unsigned char b[16]; bool operator<(const Print&o) const { return memcmp(b,o.b,16)<0; } bool operator==(const Print&o) const { return !memcmp(b,o.b,16); } };

static std::wstring gDir;                       // ...\Dirt Town\Cherry Graphics
static std::mutex gLock, gLogLock;
static std::atomic<bool> gReady{false}, gDirty{false};
static HANDLE gMutex=nullptr;

static void Log(const char*f,...){
  char t[600]; va_list a; va_start(a,f); vsnprintf(t,sizeof t,f,a); va_end(a);
  std::lock_guard<std::mutex> g(gLogLock); SYSTEMTIME s; GetLocalTime(&s);
  if(FILE*o=_wfopen((gDir+L"\\live log.txt").c_str(),L"ab")){ fprintf(o,"%04d-%02d-%02d %02d:%02d:%02d  %s\r\n",s.wYear,s.wMonth,s.wDay,s.wHour,s.wMinute,s.wSecond,t); fclose(o); } }

// A compiled shader carries its own fingerprint in bytes 4 to 19 and its size in 24 to 27.
static bool GetPrint(const void*p,size_t n,Print&o){ const unsigned char*c=(const unsigned char*)p; if(!p||n<32||memcmp(c,"DXBC",4)) return false; uint32_t z; memcpy(&z,c+24,4); if(z!=n) return false; memcpy(o.b,c+4,16); return true; }
static bool ReadAll(const std::wstring&f,Bytes&o){ FILE*i=_wfopen(f.c_str(),L"rb"); if(!i) return false; fseek(i,0,SEEK_END); long n=ftell(i); fseek(i,0,SEEK_SET); if(n<32||n>8000000){ fclose(i); return false; } o.resize(n); bool k=fread(o.data(),1,n,i)==(size_t)n; fclose(i); return k; }

// ---- which file is which game shader ----
static std::map<Print,std::string> gName;
static void Scan(const wchar_t*sub,const char*as){
  WIN32_FIND_DATAW d; std::wstring p=gDir+L"\\"+sub+L"\\"; HANDLE h=FindFirstFileW((p+L"*.dxil").c_str(),&d); if(h==INVALID_HANDLE_VALUE) return;
  do{ unsigned char head[36]; FILE*i=_wfopen((p+d.cFileName).c_str(),L"rb"); if(!i) continue; bool k=fread(head,1,32,i)==32&&!memcmp(head,"DXBC",4); fclose(i); if(!k) continue;
    char n[260]; WideCharToMultiByte(CP_UTF8,0,d.cFileName,-1,n,sizeof n,nullptr,nullptr); Print q; memcpy(q.b,head+4,16);
    gName[q]=(as&&strcmp(n,"bloom_down_fs.dxil"))?as:n; }while(FindNextFileW(h,&d)); FindClose(h); }
static void ScanAll(){ static std::once_flag f; std::call_once(f,[]{ Scan(L"backup",nullptr); Scan(L"on",nullptr); Scan(L"staging5",nullptr); Scan(L"light","outline_fs.dxil"); Scan(L"clouds","sky_fs.dxil"); Scan(L"blur","composite_fs.dxil"); Scan(L"picture","fxaa_fs.dxil"); WIN32_FIND_DATAW d; HANDLE h=FindFirstFileW((gDir+L"\\paint\\*").c_str(),&d); if(h!=INVALID_HANDLE_VALUE){ do if((d.dwFileAttributes&FILE_ATTRIBUTE_DIRECTORY)&&d.cFileName[0]!=L'.') Scan((std::wstring(L"paint\\")+d.cFileName).c_str(),nullptr); while(FindNextFileW(h,&d)); FindClose(h); } Log("knows %d shader files",(int)gName.size()); }); }

// ---- drawing steps we remember ----
// The game builds all its steps again now and then (for each mod's picture, for one), so the same shader is kept only once.
typedef std::shared_ptr<const Bytes> Blob;
static std::map<Print,std::weak_ptr<const Bytes>> gBlob;
static Blob Keep(const Print&k,const void*p,size_t n){ std::lock_guard<std::mutex> g(gLock); auto&w=gBlob[k]; Blob b=w.lock(); if(!b||b->size()!=n){ b=std::make_shared<const Bytes>((const unsigned char*)p,(const unsigned char*)p+n); w=b; } return b; }
struct Rec {
  D3D12_GRAPHICS_PIPELINE_STATE_DESC d; ID3D12Device*dev; ID3D12PipelineState*pso;
  Blob vs,ps; ULONGLONG gone=0; std::vector<D3D12_INPUT_ELEMENT_DESC> in; std::vector<std::string> inName;
  Print vp,pp; std::string vn,pn; std::map<std::pair<Print,Print>,ID3D12PipelineState*> made; };
static std::vector<Rec*> gRec;

// Small table the game's drawing thread can read without waiting: old step -> new step.
// Only the worker writes to it. TOMB marks a place whose step the game has thrown away.
static const int SLOTS=16384;
static ID3D12PipelineState*const TOMB=(ID3D12PipelineState*)1;
static std::atomic<ID3D12PipelineState*> gKey[SLOTS], gVal[SLOTS];
static int Slot(ID3D12PipelineState*p){ uintptr_t x=(uintptr_t)p>>4; return (int)((x^(x>>12)^(x>>24))&(SLOTS-1)); }
static bool SetSwap(ID3D12PipelineState*p,ID3D12PipelineState*to){ int i=Slot(p),free=-1; for(int n=0;n<SLOTS;n++,i=(i+1)&(SLOTS-1)){ ID3D12PipelineState*k=gKey[i].load(); if(k==p){ gVal[i].store(to); return true; } if(k==TOMB){ if(free<0) free=i; continue; } if(!k){ if(free<0) free=i; break; } }
  if(!to) return true;                                                                      // nothing to swap needs no place
  if(free<0) return false;
  gVal[free].store(to); gKey[free].store(p,std::memory_order_release); return true; }
static void DropSwap(ID3D12PipelineState*p){ int i=Slot(p); for(int n=0;n<SLOTS;n++,i=(i+1)&(SLOTS-1)){ ID3D12PipelineState*k=gKey[i].load(); if(!k) return; if(k==p){ gVal[i].store(nullptr);
      if(!gKey[(i+1)&(SLOTS-1)].load()){ gKey[i].store(nullptr); for(int b=(i-1)&(SLOTS-1);gKey[b].load()==TOMB;b=(b-1)&(SLOTS-1)) gKey[b].store(nullptr); } else gKey[i].store(TOMB); return; } } }
static inline ID3D12PipelineState* Swap(ID3D12PipelineState*p){ if(!p) return p; int i=Slot(p); for(int n=0;n<SLOTS;n++,i=(i+1)&(SLOTS-1)){ ID3D12PipelineState*k=gKey[i].load(std::memory_order_acquire); if(!k) return p; if(k==p){ ID3D12PipelineState*v=gVal[i].load(); return v?v:p; } } return p; }

// ---- hooks ----
typedef HRESULT(WINAPI*CreatePso_t)(ID3D12Device*,const D3D12_GRAPHICS_PIPELINE_STATE_DESC*,REFIID,void**);
typedef void(WINAPI*SetPso_t)(ID3D12GraphicsCommandList*,ID3D12PipelineState*);
typedef HRESULT(WINAPI*Reset_t)(ID3D12GraphicsCommandList*,ID3D12CommandAllocator*,ID3D12PipelineState*);
typedef HRESULT(WINAPI*CreateDevice_t)(IUnknown*,D3D_FEATURE_LEVEL,REFIID,void**);
static CreatePso_t oCreatePso; static CreateDevice_t oCreateDevice;

// The list the game draws with can come in more than one flavour, so up to 8 are handled.
static const int MAXH=8; static SetPso_t oSet[MAXH]; static Reset_t oReset[MAXH]; static std::atomic<void*> aSet[MAXH], aReset[MAXH]; static std::mutex gHookLock;
static void EnsureSet(ID3D12GraphicsCommandList*l);
template<int N> static void WINAPI hSet(ID3D12GraphicsCommandList*l,ID3D12PipelineState*p){ oSet[N](l,Swap(p)); }
template<int N> static HRESULT WINAPI hReset(ID3D12GraphicsCommandList*l,ID3D12CommandAllocator*a,ID3D12PipelineState*p){ HRESULT r=oReset[N](l,a,Swap(p)); if(SUCCEEDED(r)) EnsureSet(l); return r; }
static SetPso_t tSet[MAXH]={hSet<0>,hSet<1>,hSet<2>,hSet<3>,hSet<4>,hSet<5>,hSet<6>,hSet<7>};
static Reset_t tReset[MAXH]={hReset<0>,hReset<1>,hReset<2>,hReset<3>,hReset<4>,hReset<5>,hReset<6>,hReset<7>};
static void* Method(void*obj,int i){ return (*(void***)obj)[i]; }
template<class F> static void Ensure(void*at,std::atomic<void*>*seen,F*orig,F*mine,const char*what){
  for(int i=0;i<MAXH;i++){ void*s=seen[i].load(); if(s==at) return; if(!s) break; }
  std::lock_guard<std::mutex> g(gHookLock);
  for(int i=0;i<MAXH;i++){ void*s=seen[i].load(); if(s==at) return; if(!s){ MH_STATUS r=MH_CreateHook(at,(void*)mine[i],(void**)&orig[i]); if(r==MH_OK) r=MH_EnableHook(at); seen[i].store(at); Log("%s %d: %s",what,i,MH_StatusToString(r)); return; } } }
static void EnsureSet(ID3D12GraphicsCommandList*l){ Ensure(Method(l,25),aSet,oSet,tSet,"draw hook"); }
static void EnsureReset(ID3D12GraphicsCommandList*l){ Ensure(Method(l,10),aReset,oReset,tReset,"list hook"); }

static HRESULT WINAPI hCreatePso(ID3D12Device*dev,const D3D12_GRAPHICS_PIPELINE_STATE_DESC*d,REFIID iid,void**out){
  HRESULT hr=oCreatePso(dev,d,iid,out);
  if(FAILED(hr)||!d||!out||!*out) return hr;
  try{
    ScanAll(); Print v{},p{}; std::string vn,pn;
    if(GetPrint(d->VS.pShaderBytecode,d->VS.BytecodeLength,v)){ auto i=gName.find(v); if(i!=gName.end()) vn=i->second; }
    if(GetPrint(d->PS.pShaderBytecode,d->PS.BytecodeLength,p)){ auto i=gName.find(p); if(i!=gName.end()) pn=i->second; }
    if((vn.empty()&&pn.empty())||d->StreamOutput.NumEntries||d->GS.pShaderBytecode||d->HS.pShaderBytecode||d->DS.pShaderBytecode||!d->pRootSignature) return hr;
    ID3D12PipelineState*pso=nullptr; if(FAILED(((IUnknown*)*out)->QueryInterface(IID_ID3D12PipelineState,(void**)&pso))) return hr;   // kept, so its address is never reused
    Rec*r=new Rec(); r->d=*d; r->dev=dev; r->pso=pso; r->vp=v; r->pp=p; r->vn=vn; r->pn=pn; dev->AddRef(); d->pRootSignature->AddRef();
    r->vs=Keep(v,d->VS.pShaderBytecode,d->VS.BytecodeLength); r->ps=d->PS.pShaderBytecode?Keep(p,d->PS.pShaderBytecode,d->PS.BytecodeLength):std::make_shared<const Bytes>();
    for(UINT i=0;i<d->InputLayout.NumElements;i++){ r->in.push_back(d->InputLayout.pInputElementDescs[i]); r->inName.push_back(d->InputLayout.pInputElementDescs[i].SemanticName); }
    for(size_t i=0;i<r->in.size();i++) r->in[i].SemanticName=r->inName[i].c_str();
    r->d.InputLayout.pInputElementDescs=r->in.empty()?nullptr:r->in.data(); r->d.CachedPSO={}; r->d.StreamOutput={};
    { std::lock_guard<std::mutex> g(gLock); gRec.push_back(r); } gDirty=true;
    { auto&b=d->BlendState.RenderTarget[0]; static std::atomic<int> said{0}; if(b.BlendEnable&&said++<3) Log("blended step: %s %s, factors %d %d",vn.c_str(),pn.c_str(),(int)b.SrcBlend,(int)b.DestBlend); }
  }catch(...){}
  return hr; }

static void HookDevice(ID3D12Device*dev){
  static std::mutex m; std::lock_guard<std::mutex> g(m); if(gReady) return;
  void*at=Method(dev,10); MH_STATUS s=MH_CreateHook(at,(void*)hCreatePso,(void**)&oCreatePso); if(s==MH_OK) s=MH_EnableHook(at); Log("step hook: %s",MH_StatusToString(s)); if(s!=MH_OK) return;
  ID3D12CommandAllocator*a=nullptr; ID3D12GraphicsCommandList*l=nullptr;
  if(SUCCEEDED(dev->CreateCommandAllocator(D3D12_COMMAND_LIST_TYPE_DIRECT,IID_ID3D12CommandAllocator,(void**)&a))&&SUCCEEDED(dev->CreateCommandList(0,D3D12_COMMAND_LIST_TYPE_DIRECT,a,nullptr,IID_ID3D12GraphicsCommandList,(void**)&l))){
    EnsureSet(l); EnsureReset(l); l->Close(); EnsureReset(l); a->Reset(); if(SUCCEEDED(l->Reset(a,nullptr))){ EnsureSet(l); l->Close(); } }
  if(l) l->Release();
  if(a) a->Release();
  gReady=true; }

static HRESULT WINAPI hCreateDevice(IUnknown*ad,D3D_FEATURE_LEVEL f,REFIID iid,void**out){
  HRESULT hr=oCreateDevice(ad,f,iid,out);
  if(SUCCEEDED(hr)&&out&&*out){ ID3D12Device*d=nullptr; if(SUCCEEDED(((IUnknown*)*out)->QueryInterface(IID_ID3D12Device,(void**)&d))){ HookDevice(d); d->Release(); } }
  return hr; }

// ---- the menu's list ----
struct Plan { std::string id; std::map<std::string,std::wstring> file; };
static bool ReadPlan(Plan&p){
  FILE*i=_wfopen((gDir+L"\\live.txt").c_str(),L"rb"); if(!i) return false; std::string t; char b[2048]; size_t n; while((n=fread(b,1,sizeof b,i))>0&&t.size()<65536) t.append(b,n); fclose(i);
  size_t a=0; bool end=false; while(a<t.size()){ size_t e=t.find('\n',a); if(e==std::string::npos) e=t.size(); std::string l=t.substr(a,e-a); a=e+1; while(!l.empty()&&(l.back()=='\r'||l.back()==' ')) l.pop_back();
    if(l=="end"){ end=true; break; } size_t q=l.find('='); if(q==std::string::npos) continue; std::string k=l.substr(0,q),v=l.substr(q+1);
    if(k=="id"){ p.id=v; continue; }
    bool ok=!v.empty()&&v.find("..")==std::string::npos; for(char c:v) if(!(isalnum((unsigned char)c)||c=='_'||c=='\\'||c=='.')) ok=false;      // only files in our own folder
    if(ok) p.file[k]=std::wstring(v.begin(),v.end()); }
  return end&&!p.id.empty(); }
static uint64_t Stamp(){ WIN32_FILE_ATTRIBUTE_DATA d; if(!GetFileAttributesExW((gDir+L"\\live.txt").c_str(),GetFileExInfoStandard,&d)) return 0; return ((uint64_t)d.ftLastWriteTime.dwHighDateTime<<32)|d.ftLastWriteTime.dwLowDateTime; }

struct Job { Rec*r; Print v,p; const Bytes*vb,*pb; ID3D12PipelineState*got; };
static bool Apply(const Plan&pl,uint64_t stamp,int&built,int&bad){
  std::vector<Rec*> recs; { std::lock_guard<std::mutex> g(gLock); recs=gRec; }
  std::map<std::string,Bytes> data; std::map<std::string,Print> pr;
  for(auto&k:pl.file){ Bytes b; Print q; if(ReadAll(gDir+L"\\"+k.second,b)&&GetPrint(b.data(),b.size(),q)){ data[k.first]=std::move(b); pr[k.first]=q; } else { Log("cannot read a file for %s",k.first.c_str()); bad++; } }
  std::vector<Job> all; std::vector<size_t> todo;
  for(Rec*r:recs){ Job j{r,r->vp,r->pp,r->vs.get(),r->ps.get(),nullptr}; if(!r->vn.empty()&&pr.count(r->vn)){ j.v=pr[r->vn]; j.vb=&data[r->vn]; } if(!r->pn.empty()&&pr.count(r->pn)){ j.p=pr[r->pn]; j.pb=&data[r->pn]; }
    if(j.v==r->vp&&j.p==r->pp) j.got=r->pso; else { auto i=r->made.find({j.v,j.p}); if(i!=r->made.end()) j.got=i->second; else todo.push_back(all.size()); } all.push_back(j); }
  std::atomic<size_t> next{0}; std::atomic<bool> stop{false}; std::vector<std::thread> t; unsigned n=std::thread::hardware_concurrency(); n=n>8?6:(n>3?n/2:1);
  for(unsigned k=0;k<n&&k<todo.size();k++) t.emplace_back([&]{ SetThreadPriority(GetCurrentThread(),THREAD_PRIORITY_BELOW_NORMAL);
    for(;;){ size_t i=next++; if(i>=todo.size()||stop) return; if(Stamp()!=stamp){ stop=true; return; }                 // the menu changed again: start over with the newest
      Job&j=all[todo[i]]; D3D12_GRAPHICS_PIPELINE_STATE_DESC d=j.r->d; d.VS={j.vb->data(),j.vb->size()}; if(!j.pb->empty()) d.PS={j.pb->data(),j.pb->size()}; else d.PS={};
      ID3D12PipelineState*p=nullptr; HRESULT hr=oCreatePso(j.r->dev,&d,IID_ID3D12PipelineState,(void**)&p); if(SUCCEEDED(hr)&&p) j.got=p; else Log("%s %s would not build (%08x)",j.r->vn.c_str(),j.r->pn.c_str(),(unsigned)hr); } });
  for(auto&x:t) x.join();
  for(size_t i:todo) if(all[i].got) all[i].r->made[{all[i].v,all[i].p}]=all[i].got;
  if(stop) return false;
  // all built: swap everything together. Old steps are kept, because the graphics card may still be using them.
  for(size_t i:todo){ if(all[i].got) built++; else bad++; }
  for(Job&j:all) if(j.got&&!SetSwap(j.r->pso,j.got==j.r->pso?nullptr:j.got)) bad++;
  return true; }

// Lets go of steps the game itself has thrown away: when ours is the only hold left on one, and has been for 5 seconds.
static int Tidy(){
  std::vector<Rec*> dead; ULONGLONG now=GetTickCount64();
  { std::lock_guard<std::mutex> g(gLock); size_t w=0; for(size_t i=0;i<gRec.size();i++){ Rec*r=gRec[i]; r->pso->AddRef(); ULONG left=r->pso->Release(); if(left>1) r->gone=0; else if(!r->gone) r->gone=now; else if(now-r->gone>5000){ dead.push_back(r); continue; } gRec[w++]=r; } gRec.resize(w); }
  for(Rec*r:dead){ DropSwap(r->pso); for(auto&m:r->made) if(m.second) m.second->Release(); r->pso->Release(); r->d.pRootSignature->Release(); r->dev->Release(); delete r; }
  if(!dead.empty()){ std::lock_guard<std::mutex> g(gLock); for(auto i=gBlob.begin();i!=gBlob.end();) if(i->second.expired()) i=gBlob.erase(i); else ++i; }
  return (int)dead.size(); }

static void Worker(){
  std::wstring guard=gDir+L"\\live starting.txt"; ULONGLONG t0=GetTickCount64(); bool guarded=true, active=false; uint64_t last=Stamp(); Plan pl;
  for(;;){ Sleep(100);
    if(guarded&&GetTickCount64()-t0>25000){ DeleteFileW(guard.c_str()); guarded=false; size_t n; { std::lock_guard<std::mutex> g(gLock); n=gRec.size(); } Log("running, watching %d drawing steps",(int)n); }
    if(!gReady) continue;
    { static ULONGLONG at=0,said=0; static int freed=0; ULONGLONG t=GetTickCount64(); if(t-at>2000){ at=t; freed+=Tidy(); if(freed&&t-said>60000){ said=t; size_t n; { std::lock_guard<std::mutex> g(gLock); n=gRec.size(); } Log("let go of %d old drawing steps, %d in use",freed,(int)n); freed=0; } } }
    uint64_t s=Stamp(); bool fresh=s&&s!=last; if(!fresh&&!(active&&gDirty)) continue;
    if(fresh){ Plan q; if(!ReadPlan(q)) continue; pl=q; last=s; active=true; }
    gDirty=false; ULONGLONG a=GetTickCount64(); int built=0,bad=0; try{ if(!Apply(pl,last,built,bad)) continue; }catch(...){ bad++; Log("could not apply"); }
    if(built||fresh){ Log("change %s: %d built, %d failed, %d ms",pl.id.c_str(),built,bad,(int)(GetTickCount64()-a));
      if(FILE*o=_wfopen((gDir+L"\\live done.txt").c_str(),L"wb")){ fprintf(o,"%s %s",pl.id.c_str(),bad?"failed":"ok"); fclose(o); } } } }

// If the game made its device before loading this, find it (Windows hands back the same one).
static void Late(){ for(int i=0;i<100&&!gReady;i++){ if(GetModuleHandleW(L"D3D12Core.dll")||i>30){ ID3D12Device*d=nullptr; if(oCreateDevice&&SUCCEEDED(oCreateDevice(nullptr,D3D_FEATURE_LEVEL_11_0,IID_ID3D12Device,(void**)&d))){ HookDevice(d); d->Release(); } return; } Sleep(100); } }

static bool Start(HMODULE me){
  wchar_t p[1024]; DWORD n=GetModuleFileNameW(me,p,1024); if(!n||n>=1024) return false; std::wstring f(p); gDir=f.substr(0,f.find_last_of(L"\\/"))+L"\\Cherry Graphics";
  if(GetFileAttributesW((gDir+L"\\Overlay.ps1").c_str())==INVALID_FILE_ATTRIBUTES) return false;
  DeleteFileW((gDir+L"\\live log.txt").c_str()); DeleteFileW((gDir+L"\\live done.txt").c_str());
  if(GetFileAttributesW((gDir+L"\\live off.txt").c_str())!=INVALID_FILE_ATTRIBUTES){ Log("off, because of live off.txt"); return false; }
  std::wstring guard=gDir+L"\\live starting.txt";
  if(GetFileAttributesW(guard.c_str())!=INVALID_FILE_ATTRIBUTES){ DeleteFileW(guard.c_str()); if(FILE*o=_wfopen((gDir+L"\\live off.txt").c_str(),L"wb")){ fputs("The game closed badly last time while live update was starting, so it is off. Delete this file to try again.\r\n",o); fclose(o); } Log("off: the game closed badly last time"); return false; }
  if(FILE*o=_wfopen(guard.c_str(),L"wb")) fclose(o);
  if(MH_Initialize()!=MH_OK) return false;
  HMODULE d=GetModuleHandleW(L"d3d12.dll"); if(!d) d=LoadLibraryW(L"d3d12.dll"); void*c=d?(void*)GetProcAddress(d,"D3D12CreateDevice"):nullptr; if(!c){ Log("no Direct3D 12"); return false; }
  bool core=GetModuleHandleW(L"D3D12Core.dll")!=nullptr; MH_STATUS s=MH_CreateHook(c,(void*)hCreateDevice,(void**)&oCreateDevice); if(s==MH_OK) s=MH_EnableHook(c); Log("start 1.2, device hook: %s, graphics %s",MH_StatusToString(s),core?"already started":"not started yet");
  gMutex=CreateMutexW(nullptr,FALSE,L"CherryGraphicsLive");                                  // tells the menu that live update is here
  std::thread(Worker).detach(); std::thread(Late).detach(); return true; }

extern "C" __declspec(dllexport) const char CherryMark[]="CherryGraphicsLive 1.2 - optional live update for Cherry Graphics";
BOOL WINAPI DllMain(HINSTANCE h,DWORD why,LPVOID){ if(why==DLL_PROCESS_ATTACH){ DisableThreadLibraryCalls(h); Start(h); } else if(why==DLL_PROCESS_DETACH&&!gDir.empty()) DeleteFileW((gDir+L"\\live starting.txt").c_str()); return TRUE; }

// The three calls the game's library expects from a file with this name. They do nothing.
extern "C" {
__declspec(dllexport) void WINAPI PIXBeginEventOnCommandList(ID3D12GraphicsCommandList*,UINT64,PCSTR){}
__declspec(dllexport) void WINAPI PIXEndEventOnCommandList(ID3D12GraphicsCommandList*){}
__declspec(dllexport) void WINAPI PIXSetMarkerOnCommandList(ID3D12GraphicsCommandList*,UINT64,PCSTR){}
}
