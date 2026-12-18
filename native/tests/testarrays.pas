program TestArrays;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Math,CalcCore,CalcProgram,CalcDoc,CalcMath,CalcPlot;
var E:TCalcEngine; P:TCalcProgram; L,O:TStringList; Count:Integer; S:string;
procedure Check(B:Boolean; const Name:string);
begin Inc(Count); if not B then raise Exception.Create('FAILED: '+Name) end;
procedure Value(const X,Y:string);
var A,B:TQuantity; I:Integer;
begin
 A:=E.Eval(X); B:=E.Eval(Y); Check(A.IsVector=B.IsVector,X+' shape'); Check(Compatible(A,B),X+' units');
 if A.IsVector then begin Check((A.Rows=B.Rows) and (A.Cols=B.Cols),X+' dimensions'); for I:=0 to High(A.Items) do Check(Abs(A.Items[I].V-B.Items[I].V)<1e-8,X+' entry '+IntToStr(I)) end else Check(Abs(A.V-B.V)<1e-8,X+' value');
end;
procedure Reject(const X:string);
var Failed:Boolean;
begin Failed:=False; try E.Eval(X) except Failed:=True end; Check(Failed,'reject '+X) end;
procedure RejectProgram(const Source:string);
var Temp:TStringList; Failed:Boolean;
begin
 Failed:=False; L.Text:=Source; Temp:=nil; try Temp:=P.Execute(L) except Failed:=True end; Temp.Free; Check(Failed,'reject program '+Source);
end;
procedure Run(const S:string);
begin L.Text:=S; O.Free; O:=P.Execute(L) end;
begin
 E:=TCalcEngine.Create; P:=TCalcProgram.Create(E); L:=TStringList.Create; O:=nil;
 try
 Value('[1 2 3]','[1,2,3]'); Value('[1 -2 +3]','[1,-2,3]'); Value('[1 - 2, 3]','[-1,3]');
 E.Statement('aa=2'); E.Statement('bb=3'); Value('[aa bb (aa+bb)]','[2,3,5]'); Value('[1m 20cm 0]','[1m,0.2m,0m]');
 E.Statement('A=[1 2;3 4]'); E.Statement('B=[2 0;1 2]');
 Value('A+B','[3 2;4 6]'); Value('A-1','[0 1;2 3]'); Value('2*A','[2 4;6 8]'); Value('A*B','[4 4;10 8]');
 Value('A.*B','[2 0;3 8]'); Value('A./2','[0.5 1;1.5 2]'); Value('2.\A','[0.5 1;1.5 2]'); Value('A.^2','[1 4;9 16]'); Value('A^2','[7 10;15 22]'); Value('A^0','[1 0;0 1]');
 Value('A''','[1 3;2 4]'); Value('A.''','[1 3;2 4]'); Value('transpose(A)','[1 3;2 4]');
 Value('A(2,1)','3'); Value('A(2)','3'); Value('A(3)','2'); E.Statement('A(2,1)=7 % Changed'); Value('A(2)','7'); E.Statement('A(min(1,2),2)=6'); Value('A(1,2)','6');
 E.Statement('saved=A'); E.Statement('A(1)=9'); Value('saved(1)','1');
 Value('[1 2]*[3;4]','11'); Value('[1;2]*[3 4]','[3 4;6 8]');
 Value('[2 0;0 4]\[4;8]','[2;2]'); Value('[4 8]/[2 0;0 4]','[2 2]'); Value('[2 0;0 4]^-1','[0.5 0;0 0.25]'); Value('[0 1;2 3]\[1;5]','[1;1]'); Value('[2/m 0/m;0/m 4/m]\[4N;8N]','[2N*m;2N*m]');
 E.Statement('loads=[1 2;3 4] %kN%Loads'); Value('loads(2,1)','3kN'); Value('loads*2m','[2 4;6 8]*kN*m');
 S:=E.Statement('loads(1,2)=5 %kN%Changed load'); Check(Pos('Changed load',S)>0,'indexed assignment description'); Value('loads(1,2)','5kN');
 Value('[1m 2m]+[30cm 40cm]','[1.3m 2.4m]'); Value('sqrt([4m^2 9m^2])','[2m 3m]'); Value('sin([0 pi/2])','[0 1]');
 Value('1:2:7','[1 3 5 7]'); Value('[0:2:4]','[0 2 4]'); Value('0m:20cm:60cm','[0m 0.2m 0.4m 0.6m]'); Value('linspace(0m,1m,3)','[0m 0.5m 1m]');
 Value('size(A)','[2 2]'); Value('size(A,2)','2'); Value('length(A)','2'); Value('numel(A)','4'); Reject('inv(A,2)'); Reject('transpose(A,2)'); Reject('size(A,1m)');
 Reject('A(0)'); Reject('A(5)'); Reject('A(1.5)'); Reject('A(1m)'); Reject('A(3,1)'); Reject('[1 2;3]'); Reject('[1m 2s]'); Reject('A*[1 2]'); Value('[1 2]/[1 2]','1'); Reject('[1 2;2 4]^-1'); Reject('A^0.5'); Reject('[1m 2m]+1s'); Reject('[1e200 1e200]*[1e200;1e200]');
 Run('f=1'+#10+'f=@(x) x+1'+#10+'fresh=f(2)'); Value('fresh','3');
 Run('factor=2'+#10+'f = @(x) factor*x^2 % Result'+#10+'factor=10'+#10+'answer=f(3)'+#10+'values=f([1 2 3])'); Value('answer','18'); Value('values','[2 8 18]');
 Run('force = @(x) x*2 %kN%Force'+#10+'computed=force(3) %kN%Computed force'); Value('computed','6kN'); Check(Pos('Computed force',O.Text)>0,'anonymous output description');
 Run('f = @(x) sin(x) + 0.1*x^2'+#10+'xx=linspace(0,2,20)'+#10+'yy=f(xx)'+#10+'plot(xx,yy,"r--","linewidth",2);'+#10+'grid on'+#10+'line("xdata",[1 1],"ydata",[0 2],"color","red","linewidth",1);'+#10+'title("Moment & shear");'+#10+'xlabel("Depth [ m ]");'+#10+'ylabel(''Moment [ kN.m ]'');');
 S:=O.Text; Check(Pos(PlotOutputPrefix,S)>0,'plot emitted'); Check(Pos('Moment &amp; shear',S)>0,'plot title escaped'); Check(Pos('Depth [ m ]',S)>0,'x axis label'); Check(Pos('Moment [ kN.m ]',S)>0,'y axis label'); Check(Pos('stroke-dasharray="8 5"',S)>0,'line style'); Check(Pos('stroke="#dce3ea"',S)>0,'grid');
 Run('plot([0 1], [0 2])'+#10+'hold on'+#10+'plot([0 1], [2 0])'); Check(O.Count=1,'hold adds to same graph'); Check(Pos('points="',O.Text)>0,'held graph emitted');
 Run('plot([0 1], [0 1])'+#10+'plot([0 1], [1 0])'); Check(O.Count=2,'independent plot commands create two graphs');
 Run('plot([0 1]'', [0 2]'')'); Check(Pos('<polyline',O.Text)>0,'transposed vectors in plot command');
 Run('plot(f, [0 5])'); Check(Pos('<polyline',O.Text)>0,'function sampled for plot');
 S:=BuildDocument('>>'+#10+'A=[1 2;3 4] %kN%Matrix'+#10+'f=@(x) x^2'+#10+'plot(f,[0 2]);'+#10+'title("Sample")'+#10+'<<',ExpandFileName('/tmp/array-test.calc'));
 Check(Pos('mat(delim:',S)>0,'matrix math typesetting'); Check(Pos('format: "svg"',S)>0,'plot embedded in document');
 RejectProgram('plot([1 2],[1 2 3])');
 RejectProgram('plot([1 2],[1m 2m])'+#10+'line("xdata",[1 2],"ydata",[1s 2s])');
 RejectProgram('plot([1 2],[1 2],"linewidth",0)');
 RejectProgram('bad=@(x) [x x^2]'+#10+'plot(bad)');
 RejectProgram('badunit=@(x) x %m%Distance'+#10+'answer=badunit(1s)');
 WriteLn(Count,' array, function and plot checks passed');
 finally O.Free; L.Free; P.Free; E.Free end;
end.
