program TestRegions;
{$mode objfpc}{$H+}
uses Classes,SysUtils,CalcRegions;
var R:TCalcRegions; L:TStringList; I,N:Integer; Started:QWord;
procedure Check(OK:Boolean; const Name:string);
begin Inc(N); if not OK then raise Exception.Create(Name) end;
begin
 R:=TCalcRegions.Create; L:=TStringList.Create;
 try
 L.Text:='for prose'+#10+'% >> hidden'+#10+'>>'+#10+'x=1'+#10+
 'for i=1:3'+#10+'if i>1'+#10+'while x<4'+#10+'x=x+1'+#10+'endwhile'+#10+'end'+#10+'% endfor'+#10+'endfor'+#10+'x=2'+#10+'<<'+#10+
 '>> hidden'+#10+'x=3'+#10+'<<'+#10+'Visible';
 R.Update(L);
 for I:=0 to L.Count-1 do Check(R.IsShaded(I)=(((I>=4) and (I<=11)) or ((I>=14) and (I<=16))),'region at line '+IntToStr(I+1));
 Check(not R.IsShaded(-1) and not R.IsShaded(L.Count),'bounds');
 L.Text:='---'+#10+'title: Sample'+#10+'>> hidden'+#10+'---'+#10+'Text'+#10+'>> inline=2 <<'+#10+'Text'; R.Update(L);
 for I:=0 to L.Count-1 do Check(not R.IsShaded(I),'metadata and inline math do not open regions');
 L.Text:='>>'+#10+'function y=f(x)'+#10+'for i=1:3'+#10+'y=x'+#10+'end'+#10+'endfunction'+#10+'x=2'+#10+'<<'; R.Update(L);
 Check(R.IsShaded(1) and R.IsShaded(4) and R.IsShaded(5) and not R.IsShaded(6),'function and nested loop shaded through their closing end');
 L.Text:='>>'+#10+'if x>0'+#10+'x=1'+#10+'elseif x<0'+#10+'x=-1'+#10+'else'+#10+'x=0'+#10+'endif'+#10+'x=2'+#10+'<<'; R.Update(L);
 for I:=0 to L.Count-1 do Check(R.IsShaded(I)=((I>=1) and (I<=7)),'conditional branches shaded at line '+IntToStr(I+1));
 L.Text:='>> hidden'+#10+'x=1'; R.Update(L); Check(R.IsShaded(1),'unfinished hidden region while editing');
 L.Text:='>>'+#10+'for i=1:3'+#10+'x=i'; R.Update(L); Check(R.IsShaded(2),'unfinished loop while editing');
 L.Clear; R.Update(L); Check(not R.IsShaded(0),'clearing removes shading');
 L.Add('>>'); for I:=1 to 10000 do begin L.Add('for i=1:3'); L.Add('x=i'); L.Add('endfor') end; L.Add('<<');
 Started:=GetTickCount64; R.Update(L); WriteLn('30,002 source lines classified in ',GetTickCount64-Started,' ms');
 Check(R.IsShaded(29999) and not R.IsShaded(30001),'large document boundaries');
 WriteLn(N,' editor region checks passed');
 finally L.Free; R.Free end;
end.
