program TestFEM;
{$mode objfpc}{$H+}
uses Classes,SysUtils,Math,CalcCore,CalcProgram,CalcPlot,CalcConsole,ProgramLines,PlotSyntax;
var E:TCalcEngine; P:TCalcProgram; Lines,Output,Expected:TStringList; Tests:Integer;
    A,B,V,D,Q,Mode:TQuantity; I,J,K,N:Integer; F:TFormatSettings;
    Residual,NormA,NormB,NormV,AV,BV,Reference,Correlation,MaxError,Error:Double;
    Settings:TPlotSeriesSettings; SavedSource:string; Gram:TQuantity;
procedure Check(OK:Boolean; const Name:string);
begin Inc(Tests); if not OK then raise Exception.Create('FAILED: '+Name) end;
procedure Value(const X,Y:string);
var Left,Right:TQuantity; J:Integer;
begin
 Left:=E.Eval(X); Right:=E.Eval(Y); Check(Left.IsVector=Right.IsVector,X+' shape'); Check(Compatible(Left,Right),X+' units');
 if Left.IsVector then begin Check((Left.Rows=Right.Rows) and (Left.Cols=Right.Cols),X+' dimensions'); Check(Length(Left.Items)=Length(Right.Items),X+' count'); for J:=0 to High(Left.Items) do Check(Abs(Left.Items[J].V-Right.Items[J].V)<1e-9,X+' value '+IntToStr(J)) end
 else Check(Abs(Left.V-Right.V)<1e-9,X+' value');
end;
procedure Reject(const S:string);
var Failed:Boolean;
begin Failed:=False; try E.Eval(S) except Failed:=True end; Check(Failed,'reject '+S) end;
procedure Run(const Source:string);
begin Lines.Text:=Source; Output.Free; Output:=nil; Output:=P.Execute(Lines) end;
procedure RejectProgram(const Source,Message:string);
var Failed:Boolean;
begin Failed:=False; try Run(Source) except on Ex:Exception do Failed:=Pos(Message,Ex.Message)>0 end; Check(Failed,'reject '+Message) end;
begin
 E:=TCalcEngine.Create; P:=TCalcProgram.Create(E,False); Lines:=TStringList.Create; Expected:=TStringList.Create; Output:=nil;
 F:=DefaultFormatSettings; F.DecimalSeparator:='.';
 try
 Value('zeros(2)','[0 0;0 0]'); Value('zeros(2,3)','[0 0 0;0 0 0]'); Value('zeros([2 1])','[0;0]');
 Value('ones(2,1)','[1;1]'); Value('eye(2,3)','[1 0 0;0 1 0]'); Value('zeros(0,3)','zeros(0,3)');
 Q:=E.Eval('zeros(102)'); Check((Q.Rows=102) and (Length(Q.Items)=10404),'original 102-DOF allocation');
 Reject('zeros(513)'); Reject('zeros(-1)'); Reject('zeros(2.1)'); Reject('zeros(2m)'); Reject('ones([1 2 3])');
 Value('diag([1 2;3 4])','[1;4]'); Value('diag([1 2]*kN)','[1 0;0 2]*kN'); Value('diag([1 2],1)','[0 1 0;0 0 2;0 0 0]');
 Value('diag([1 2;3 4],-1)','[3]'''); Value('diag([1 2;3 4],3)','zeros(0,1)');
 Value('sort([3 1 1 2]*kN)','[1 1 2 3]*kN'); Value('sort([3 2;1 4])','[1 2;3 4]'); Value('sort([])','[]');
 Run('[sorted,indices] = sort([3 1 1 2]*kN);'); Value('indices','[2 3 4 1]'); Value('sorted','[1 1 2 3]*kN');
 Run('[difference,indices] = setdiff([3 1 3 2]*kN,[2]*kN);'); Value('difference','[1 3]*kN'); Value('indices','[2 1]');
 Value('setdiff([1 2],[1 2])','[]'); Value('setdiff([2;1],[])','[1;2]'); Reject('setdiff([1m],[1s])');
 Value('real([1 2]*m)','[1 2]*m');
 Value('eig([2 1;1 2])','[1;3]'); Value('eig([2 0;0 6]*kN,eye(2)*cm)','[200000;600000]*kg/s^2');
 Value('eig(zeros(2))','[0;0]'); Value('eig(eye(3))','[1;1;1]');
 Value('eig([-2 0;0 3])','[-2;3]');
 Reject('eig([0 1;-1 0])'); Reject('eig(eye(2),[1 0;0 0])'); Reject('eig(eye(2),[1 2;2 1])'); Reject('eig(zeros(257))');
 RejectProgram('[first,first]=eig(eye(2));','Duplicate');
 Run('[eigenvectors,eigenvalues]=eig([2 1;1 2]);'); Value('eigenvectors''*eigenvectors','eye(2)'); Value('eigenvectors*eigenvalues*eigenvectors''','[2 1;1 2]');
 Run('kg = [2 0;0 3];'+#10+'mass = 2kg;'+#10+'weight = 4 % kg % Mass unit field'+#10+'product=kg*eye(2);');
 Value('product','[2 0;0 3]'); Q:=E.Eval('mass'); Check((Q.V=2) and (Q.D[0]=1),'numeric unit suffix survives matrix kg'); Q:=E.Eval('weight'); Check((Q.V=4) and (Q.D[0]=1),'output unit survives matrix kg');
 E.ShowSubstitution:=True; Check(Pos('[2',E.Statement('mass_again=3 kg'))=0,'unit suffix is not substituted as a shadowing matrix'); E.ShowSubstitution:=False;
 Run('aa = 2 * ... % continuation note'+#10+'[1 2;'+#10+'3 4];'+#10+'bb=aa(1:2:end); % trailing comment'+#10+'printf(''Literal 100%%: %d %.4f\n'', 2, 3.25);');
 Value('aa','[2 4;6 8]'); Value('bb','[2 4]'); Check(Pos('Literal 100%: 2 3.2500'+#10,Output.Text)>0,'formatted percent, integer, precision and newline');
 Run('matrix = [1 2'+#10+'3 4];'); Value('matrix','[1 2;3 4]');
 Run('annotation = 1 % Description with unmatched [ and " quote'); Value('annotation','1');
 Run('if true % conditional comment'+#10+'printf(''A'');'+#10+'for counter=1:2'+#10+'fprintf(''%d'',counter);'+#10+'end'+#10+'printf(''B\n'');'+#10+'end'); Check(Output.Count=1,'adjacent printf calls share one report block'); Check(Pos('A12B'+#10,Output[0])>0,'formatted output order');
 Check(ConsoleFormat('printf(''%s %+08.2f\n'', ''value'', 2.5)',E)='value +0002.50'+#10,'sign and zero padding');
 Check(ConsoleFormat('printf(''%d '', [1 2;3 4])',E)='1 3 2 4 ','format cycles in column-major order');
 RejectProgram('printf(''%n'',1);','Unsupported format'); RejectProgram('fprintf(3,''hello'');','console output');
 RejectProgram('printf(''%99999f'',1);','256'); RejectProgram('printf(''%f %f'',1);','Not enough');
 RejectProgram('answer=1;'+#10+'next=...','calculation line 2');
 Run('plot([1 2],[0 1],''-o'',''LineWidth'',2);'+#10+'title(''First'');'+#10+'figure;'+#10+'plot([1 2],[1 0],''o'');'+#10+'title(''Second'');');
 Check(Output.Count=2,'figure creates independent plots'); Check(Pos('<circle',Output[0])>0,'circular markers'); Check(Pos('First',Output[0])>0,'first plot retained'); Check(Pos('Second',Output[1])>0,'second plot title'); Check(Pos('<polyline',Output[1])=0,'marker-only style');
 Settings:=TPlotSeriesSettings.Create('plot(x,y,''-o'',''LineWidth'',2);',1);
 try Check(Pos('"marker", "o"',Settings.SourceLine)>0,'plot manager preserves markers') finally Settings.Free end;
 // Execute the supplied script without changing its equations or output suppression.
 Lines.LoadFromFile('native/examples/27-column-buckling-fem.calc'); Lines.Delete(Lines.Count-1); Lines.Delete(0); SavedSource:=Lines.Text; Output.Free; Output:=nil; Output:=P.Execute(Lines);
 Check(Pos('Mode 1: 2895.5625 kN',Output.Text)>0,'supplied formatted result'); Check(Pos('Buckling Mode Shape',Output.Text)>0,'supplied mode plot');
 A:=E.Eval('Kf'); B:=E.Eval('Gf'); V:=E.Eval('V'); D:=E.Eval('D'); N:=A.Rows; Check(N=100,'100 free degrees of freedom');
 NormA:=0; NormB:=0; for I:=0 to N-1 do begin AV:=0; BV:=0; for J:=0 to N-1 do begin AV+=Abs(A.Items[I*N+J].V); BV+=Abs(B.Items[I*N+J].V) end; NormA:=Max(NormA,AV); NormB:=Max(NormB,BV) end;
 Residual:=0;
 for K:=0 to N-1 do begin
 NormV:=0; Error:=0;
 for I:=0 to N-1 do begin
 AV:=0; BV:=0; NormV:=Max(NormV,Abs(V.Items[I*N+K].V));
 for J:=0 to N-1 do begin AV+=A.Items[I*N+J].V*V.Items[J*N+K].V; BV+=B.Items[I*N+J].V*V.Items[J*N+K].V end;
 Error:=Max(Error,Abs(AV-D.Items[K*N+K].V*BV));
 end;
 Residual:=Max(Residual,Error/((NormA+Abs(D.Items[K*N+K].V)*NormB)*NormV));
 end;
 Check(Residual<1e-12,'generalized eigenpair backward error'); WriteLn('Maximum normalized eigenpair residual: ',Residual:0:16);
 Gram:=E.Eval('V''*Gf*V'); MaxError:=0;
 for I:=0 to N-1 do for J:=0 to N-1 do begin Reference:=0; if I=J then Reference:=1; MaxError:=Max(MaxError,Abs(Gram.Items[I*N+J].V-Reference)) end;
 Check(MaxError<1e-10,'B-orthonormal generalized eigenvectors');
 Expected.LoadFromFile('native/tests/fixtures/buckling-octave-loads.csv'); Q:=E.Eval('Pcr_sorted'); Check(Expected.Count=Length(Q.Items),'Octave eigenvalue count');
 MaxError:=0; for I:=0 to Expected.Count-1 do begin Reference:=StrToFloat(Expected[I],F); MaxError:=Max(MaxError,Abs(Q.Items[I].V-Reference)/Abs(Reference)) end;
 Check(MaxError<1e-8,'all 100 loads match independent GNU Octave'); WriteLn('Maximum relative eigenvalue difference: ',MaxError:0:16);
 Expected.LoadFromFile('native/tests/fixtures/buckling-octave-mode.csv'); Mode:=E.Eval('w/max(abs(w))'); Check(Expected.Count=Length(Mode.Items),'mode sample count'); Correlation:=0;
 for I:=0 to Expected.Count-1 do Correlation+=StrToFloat(Expected[I],F)*Mode.Items[I].V;
 MaxError:=0; for I:=0 to Expected.Count-1 do begin Reference:=StrToFloat(Expected[I],F); if Correlation<0 then Reference:=-Reference; MaxError:=Max(MaxError,Abs(Mode.Items[I].V-Reference)) end;
 Check(MaxError<1e-7,'first normalized mode matches Octave up to sign'); WriteLn('Maximum normalized mode difference: ',MaxError:0:16);
 Run(StringReplace(SavedSource,'k_node = 20.121','k_node = 0',[rfReplaceAll]));
 Q:=E.Eval('Pcr_sorted(1)'); Reference:=Sqr(Pi)*20000*1673/Sqr(1500);
 Check(Abs(Q.V/Reference-1)<5e-8,'zero-spring FEM agrees with analytical pinned Euler load');
 WriteLn(Tests,' FEM, eigenproblem, array, continuation, console and marker checks passed.');
 finally Output.Free; Expected.Free; Lines.Free; P.Free; E.Free end;
end.
