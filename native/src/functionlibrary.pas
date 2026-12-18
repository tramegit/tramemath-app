unit FunctionLibrary;
{$mode objfpc}{$H+}
interface
uses Classes,SysUtils,Contnrs;
type
 TFunctionEntry=class
  Name,Signature,Description,Category,Definition,FileName:string;
  IsUser:Boolean;
  function CopyEntry:TFunctionEntry;
 end;
 TFunctionCatalog=class
 private
  procedure ReadFolderTree(const Folder,Category:string; Depth:Integer);
 public
  Entries:TObjectList; Errors,Categories:TStringList;
  constructor Create; destructor Destroy; override;
  procedure Reload(const SystemFolder,PersonalFolder:string);
  procedure ReadFolder(const Folder:string);
  function Find(const Name:string):TFunctionEntry;
 end;
function ExtractFunctionAtLine(Lines:TStrings; LineIndex:Integer; out LastLine:Integer):TFunctionEntry;
function SaveLibraryFunction(Entry:TFunctionEntry; const Folder,Description:string; ReplaceExisting:Boolean=False):string;
function SystemFunctionsDirectory:string;
function PersonalFunctionsDirectory:string;
function LibraryDeclarations:TStringList;
implementation
uses StrUtils,CalcCore,CalcUnits,CalcMetadata,AppPaths,BaseUnix,CalcSyntax;
function TFunctionEntry.CopyEntry:TFunctionEntry;
begin Result:=TFunctionEntry.Create; Result.Name:=Name; Result.Signature:=Signature; Result.Description:=Description; Result.Category:=Category; Result.Definition:=Definition; Result.FileName:=FileName; Result.IsUser:=IsUser end;
function SystemFunctionsDirectory:string;
begin
 Result:=GetEnvironmentVariable('TRAMEMATH_SYSTEM_FUNCTIONS'); if Result<>'' then Exit(ExpandFileName(Result));
 try Result:=ApplicationDataDirectory+'functions' except Result:='' end;
end;
function PersonalFunctionsDirectory:string;
var Data,HomeData:string;
begin
 Result:=GetEnvironmentVariable('TRAMEMATH_USER_FUNCTIONS'); if Result<>'' then Exit(ExpandFileName(Result));
 try Data:=ApplicationDataDirectory except Data:='' end;
 if (Data<>'') and DirectoryExists(Data+'src') and DirectoryExists(Data+'bin') then Exit(Data+'functions');
 HomeData:=GetEnvironmentVariable('XDG_DATA_HOME'); if (HomeData='') or (HomeData[1]<>PathDelim) then HomeData:=GetUserDir+'.local/share';
 Result:=IncludeTrailingPathDelimiter(HomeData)+'tramemath/functions';
end;
function Clean(const Line:string):string;
begin
 Result:=Trim(Line); if StartsStr('>>',Result) then Result:=Trim(Copy(Result,3,MaxInt));
 if EndsStr('<<',Result) then Result:=Trim(Copy(Result,1,Length(Result)-2));
 if EndsStr(';',Result) then Result:=Trim(Copy(Result,1,Length(Result)-1));
end;
function FirstWord(const Line:string):string;
var I:Integer;
begin I:=1; while (I<=Length(Line)) and (Line[I] in ['a'..'z','A'..'Z','_']) do Inc(I); Result:=Copy(Line,1,I-1) end;
procedure AddBuiltins(Entries:TObjectList);
 procedure Add(const Category,Signature,Description:string);
 var E:TFunctionEntry; K:Integer;
 begin
 E:=TFunctionEntry.Create; E.Category:=Category; E.Signature:=Signature; E.Description:=Description;
 K:=Pos('(',Signature); if K=0 then K:=Pos(' ',Signature); if K=0 then K:=Length(Signature)+1;
 E.Name:=Copy(Signature,1,K-1); Entries.Add(E);
 end;
 procedure Unary(const Category,Names,Description:string);
 var L:TStringList; I:Integer;
 begin L:=TStringList.Create; try L.Delimiter:=','; L.StrictDelimiter:=True; L.DelimitedText:=Names; for I:=0 to L.Count-1 do Add(Category,L[I]+'(x)',L[I]+': '+Description) finally L.Free end end;
 begin
 Unary('Arithmetic','abs','Absolute value. Keeps the physical units; works element by element on arrays.');
 Unary('Arithmetic','sqrt','Square root. Physical dimensions are halved.');
 Add('Arithmetic','mod(x, y)','Octave-style modulo x-y*floor(x/y). The remainder follows the divisor sign; mod(x,0)=x. Element-wise on equal-sized arrays or a scalar, preserving compatible physical units.');
 Unary('Arithmetic','exp','Exponential e^x. The argument must be dimensionless.');
 Unary('Arithmetic','ln,log','Natural logarithm. The argument must be positive and dimensionless.');
 Unary('Arithmetic','log10','Base-10 logarithm. The argument must be positive and dimensionless.');
 Unary('Rounding','floor','Round down to an integer. The argument must be dimensionless.');
 Unary('Rounding','ceil','Round up to an integer. The argument must be dimensionless.');
 Unary('Rounding','round','Round to the nearest integer (ties to even). The argument must be dimensionless.');
 Unary('Trigonometry (radians)','sin,cos,tan,cot,sec,csc','Trigonometric function; x is a dimensionless angle in radians.');
 Unary('Trigonometry (radians)','asin,acos,atan,acot,asec,acsc','Inverse trigonometric function; returns an angle in radians.');
 Add('Trigonometry (radians)','atan2(y, x)','Two-argument arctangent, in radians. x and y must have compatible units.');
 Unary('Trigonometry (degrees)','sind,cosd,tand,cotd,secd,cscd','Trigonometric function; x is an angle in decimal degrees.');
 Unary('Trigonometry (degrees)','asind,acosd,atand,acotd,asecd,acscd','Inverse trigonometric function; returns decimal degrees.');
 Add('Trigonometry (degrees)','atan2d(y, x)','Two-argument arctangent, in degrees. x and y must have compatible units.');
 Unary('Conversions','deg2rad','Convert decimal degrees to radians.'); Unary('Conversions','rad2deg','Convert radians to decimal degrees.');
 Add('Reductions','min(a, b)','Minimum of scalars or all entries in arrays. Arguments must have compatible physical units.');
 Add('Reductions','max(a, b)','Maximum of scalars or all entries in arrays. Arguments must have compatible physical units.');
 Add('Reductions','sum(values)','Sum all entries of a vector or matrix, preserving physical units.');
 Add('Reductions','mean(values)','Arithmetic mean of all entries of a non-empty vector or matrix, preserving units.');
 Add('Arrays and matrices','transpose(A)','Transpose a scalar, vector or matrix, preserving units.');
 Add('Arrays and matrices','inv(A)','Inverse of a non-singular square matrix. Result units are reciprocal.');
 Add('Arrays and matrices','size(A)','Return [rows, columns]. Use size(A, dim) for a single dimension.');
 Add('Arrays and matrices','length(A)','Largest array dimension.'); Add('Arrays and matrices','numel(A)','Total number of elements.');
 Add('Arrays and matrices','linspace(start, stop, count)','Evenly spaced row vector, including both endpoints. Endpoints may carry compatible units.');
 Add('Arrays and matrices','zeros(rows, columns)','Zero matrix. zeros(n) creates an n-by-n matrix; zeros([rows columns]) also works.');
 Add('Arrays and matrices','ones(rows, columns)','Matrix of ones. A single size creates a square matrix.');
 Add('Arrays and matrices','eye(n)','Identity matrix. Also accepts eye(rows, columns).');
 Add('Polynomials','polyfit(x, y, degree)','Least-squares polynomial fit using centred/scaled Householder QR. Coefficients are returned in descending powers of x. Degree must be smaller than the sample count. Normalize physical x coordinates first; y units are retained.');
 Add('Polynomials','polyval(p, x)','Evaluate descending-order coefficients by Horner recursion, element by element; preserves the shape of x. Dimensionless x and real/complex coefficients are supported.');
 Add('Polynomials','polyvalm(p, A)','Evaluate a polynomial of a dimensionless square matrix using matrix products.');
 Add('Polynomials','roots(p)','All real and complex polynomial roots as a column vector, including zero roots. Degree limit 64. Leading zeros are ignored; ill-conditioned or nonconvergent cases report errors.');
 Add('Polynomials','poly(r)','Monic polynomial with specified real/complex roots. Coefficients use descending powers. Matrix characteristic polynomials are not supported.');
 Add('Polynomials','polyder(p)','Polynomial derivative, preserving coefficient units for a dimensionless variable.');
 Add('Polynomials','polyint(p, constant)','Polynomial antiderivative. The integration constant is optional and defaults to zero.');
 Add('Polynomials','conv(a, b)','Convolution of coefficient vectors, equivalent to polynomial multiplication. Physical dimensions multiply.');
 Add('Polynomials','deconv(a, b)','Polynomial division. [quotient, remainder] = deconv(a,b) returns both coefficient vectors.');
 Add('Polynomials','compan(p)','Companion matrix of a polynomial with a nonzero leading coefficient.');
 Add('Polynomials','polyout(p, "x")','Display the polynomial as an editable mathematical equation. The variable name is optional; this command does not return a string.');
 Add('Linear algebra','norm(x)','Euclidean vector norm, including complex entries, preserving units. Optional positive order; real matrix 1-norm and 2-norm are supported.');
 Add('Complex values','complex(real_part, imaginary_part)','Construct a complex scalar or equal-sized array. Compatible units are retained.');
 Add('Complex values','real(x)','Real component of a scalar or array, preserving units.');
 Add('Complex values','imag(x)','Imaginary component of a scalar or array, preserving units.');
 Add('Complex values','conj(x)','Complex conjugate of a scalar or array, preserving units.');
 Add('Arrays and matrices','diag(A)','Extract the main diagonal, or make a diagonal matrix from a vector. Optional signed diagonal offset. Preserves units.');
 Add('Arrays and matrices','sort(values)','Ascending stable sort. [values, indices] = sort(A) also returns one-based indices; matrices sort down columns. Preserves units.');
 Add('Arrays and matrices','setdiff(a, b)','Sorted unique values of vector a absent from b, with compatible units. Optional second output gives original indices.');
 Add('Linear algebra','eig(A, B)','Real symmetric eigenproblem A*V=B*V*D; B must be positive definite. One output returns eigenvalues; [V,D] returns paired eigenvectors and diagonal eigenvalues. Also eig(A). Order limit: 256.');
 Add('Logic','logical(x)','Convert a dimensionless scalar or array to logical values.');
 Add('Logic','any(values)','True if any dimensionless entry is nonzero.'); Add('Logic','all(values)','True if all dimensionless entries are nonzero.');
 Add('Plotting','plot(x, y)','Plot compatible vectors. Also accepts plot(y), plot(f), a function domain and style options.');
 Add('Plotting','scatter(x, y)','Plot points with optional marker size, color and marker properties.');
 Add('Plotting','stem(x, y)','Discrete data as vertical stems.');
 Add('Plotting','stairs(x, y)','Step plot of coordinate vectors.');
 Add('Plotting','bar(x, Y, "grouped")','Vertical grouped or stacked bars. Matrix columns form series.');
 Add('Plotting','barh(x, Y, "stacked")','Horizontal grouped or stacked bars.');
 Add('Plotting','area(x, Y)','Filled areas; matrix columns stack cumulatively.');
 Add('Plotting','hist(values, 10)','Histogram of a vector with a chosen bin count.');
 Add('Plotting','errorbar(x, y, error)','Vertical symmetric errors; optionally provide lower and upper vectors.');
 Add('Plotting','semilogx(x, y)','Logarithmic X-axis; X must be positive.');
 Add('Plotting','semilogy(x, y)','Logarithmic Y-axis; Y must be positive.');
 Add('Plotting','loglog(x, y)','Both axes logarithmic; coordinates must be positive.');
 Add('Plotting','fplot(f, [a b])','Sample a function adaptively over a domain. Undefined samples create gaps.');
 Add('Plotting','tmparametric(fx, fy, [a b])','TRAME Math helper: parametric X(t), Y(t) from two functions.');
 Add('Plotting','polar(theta, radius)','Polar coordinates in radians; a radius function and interval are also accepted.');
 Add('Plotting','imagesc(Z)','Matrix heatmap. Also accepts imagesc(x,y,Z).');
 Add('Plotting','contour(Z)','Matrix contours. Optional levels property sets the count.');
 Add('Plotting','legend("location", "northeast")','Show named series in a legend; use legend("off") to hide it.');
 Add('Plotting','xlim([minimum maximum])','Set horizontal axis limits in displayed units or compatible physical units.');
 Add('Plotting','ylim([minimum maximum])','Set vertical axis limits.');
 Add('Plotting','xunit("cm")','TRAME Math helper: select the displayed X-axis unit.');
 Add('Plotting','yunit("kN")','TRAME Math helper: select the displayed Y-axis unit.');
 Add('Plotting','plotsize(180, 110)','TRAME Math helper: graph width and height in millimeters.');
 Add('Plotting','axis("equal")','Equal axis proportions; axis("normal") restores normal proportions.');
 Add('Plotting','colorbar on','Show the matrix color scale; use off to hide it.');
 Add('Plotting','fill(x, y, "blue", "facealpha", 0.25)','Fill a closed polygon using coordinate vectors and a named color. facealpha controls opacity from 0 to 1; edgecolor can be none or a named color. Use hold on to overlay a curve.');
 Add('Plotting','line("xdata", x, "ydata", y)','Add a line to the current plot. Supports color, linestyle and linewidth options.');
 Add('Plotting','title("Title")','Set the current plot title.'); Add('Plotting','xlabel("X axis")','Set the current plot horizontal-axis label.'); Add('Plotting','ylabel("Y axis")','Set the current plot vertical-axis label.');
 Add('Plotting','grid on','Enable plot grid lines. Replace on with off to disable.'); Add('Plotting','hold on','Keep the current plot when adding another series. Use hold off to start a new plot.');
 Add('Output','disp(value)','Display a numeric expression, or a quoted text message with disp("message").');
 Add('Output','printf("Value: %.4f\n", value)','Formatted report text. Supports decimal, integer, scientific, general and quoted-string conversions, escapes and repeated formats for arrays.');
 Add('Output','fprintf("Value: %.4f\n", value)','Formatted report text, like printf. Optional console descriptor 1 or 2; writing external files is not supported.');
 Add('Plotting','figure()','Start an independent plot. Circular markers use plot(x,y,"-o") or the marker option.');
 Add('Constants','pi','Circle constant pi = 3.141592653589793... (dimensionless).');
 Add('Constants','true','Logical true (1).'); Add('Constants','false','Logical false (0).');
 end;
procedure ValidateName(const Name:string);
var E:TCalcEngine; Builtins:TObjectList; I:Integer;
begin
 E:=TCalcEngine.Create; Builtins:=TObjectList.Create(True);
 try E.Define(Name,Scalar(0));
 if AnsiMatchStr(Name,['if','elseif','else','for','while','function','return','break','continue','end','endif','endfor','endwhile','endfunction','include']) then raise Exception.Create('The name is a reserved keyword: '+Name);
 AddBuiltins(Builtins);
 for I:=0 to Builtins.Count-1 do if TFunctionEntry(Builtins[I]).Name=Name then raise Exception.Create('The name is reserved by a built-in function or constant: '+Name);
 finally Builtins.Free; E.Free end;
end;
function ExtractFunctionAtLine(Lines:TStrings; LineIndex:Integer; out LastLine:Integer):TFunctionEntry;
var S,Header,Name,OutputName,ArgsText,W,ExpressionText:string; EqualPos,OpenPos,ClosePos,I,J,Depth,Percent:Integer; Params:TStringList; Validator:TCalcEngine; Named:Boolean;
begin
 Result:=nil; LastLine:=LineIndex;
 if (LineIndex<0) or (LineIndex>=Lines.Count) then raise Exception.Create('Place the cursor on a function definition.');
 S:=Clean(Lines[LineIndex]); Named:=StartsStr('function ',S);
 EqualPos:=Pos('=',S); if EqualPos<2 then raise Exception.Create('Use name = @(x) expression or function result = name(x).');
 if Named then begin
 Header:=Trim(Copy(S,9,MaxInt)); EqualPos:=Pos('=',Header); OpenPos:=Pos('(',Header); ClosePos:=Pos(')',Header);
 if (EqualPos<2) or (OpenPos<=EqualPos+1) or (ClosePos<>Length(Header)) then raise Exception.Create('Use function result = name(arg1, arg2).');
 Name:=Trim(Copy(Header,EqualPos+1,OpenPos-EqualPos-1)); OutputName:=Trim(Copy(Header,1,EqualPos-1)); ArgsText:=Copy(Header,OpenPos+1,ClosePos-OpenPos-1);
 Depth:=0; LastLine:=-1;
 for I:=LineIndex+1 to Lines.Count-1 do begin
 W:=FirstWord(Clean(Lines[I])); if (W='if') or (W='for') or (W='while') or (W='function') then Inc(Depth)
 else if AnsiMatchStr(W,['end','endif','endfor','endwhile','endfunction']) then begin if Depth=0 then begin LastLine:=I; Break end; Dec(Depth) end;
 end;
 if LastLine<0 then raise Exception.Create('The function is missing endfunction or end.');
 end else begin
 Name:=Trim(Copy(S,1,EqualPos-1)); Header:=Trim(Copy(S,EqualPos+1,MaxInt));
 if not StartsStr('@(',Header) then raise Exception.Create('Place the cursor on name = @(x) expression.');
 ClosePos:=Pos(')',Header); if ClosePos<3 then raise Exception.Create('The anonymous-function parameter list is incomplete.');
 ArgsText:=Copy(Header,3,ClosePos-3); ExpressionText:=Trim(Copy(Header,ClosePos+1,MaxInt));
 if ExpressionText='' then raise Exception.Create('The function expression is empty.');
 end;
 ValidateName(Name); Params:=TStringList.Create; Validator:=TCalcEngine.Create;
 try
 Params.StrictDelimiter:=True; Params.Delimiter:=','; Params.DelimitedText:=ArgsText;
 for I:=0 to Params.Count-1 do begin Params[I]:=Trim(Params[I]); Validator.Define(Params[I],Scalar(0)); for J:=0 to I-1 do if Params[J]=Params[I] then raise Exception.Create('Duplicate parameter: '+Params[I]) end;
 if Named then Validator.Define(OutputName,Scalar(0));
 Result:=TFunctionEntry.Create;
 try
 Result.Name:=Name; Result.Signature:=Name+'('; for I:=0 to Params.Count-1 do begin if I>0 then Result.Signature+=', '; Result.Signature+=Params[I] end; Result.Signature+=')';
 Result.Category:='User functions'; Result.IsUser:=True;
 if Named then begin
 Result.Definition:=S;
 for I:=LineIndex+1 to LastLine do Result.Definition+=LineEnding+Lines[I];
 end
 else begin Result.Definition:=S+';'; Percent:=Pos('%',ExpressionText); if Percent>0 then begin Header:=Trim(Copy(ExpressionText,Percent+1,MaxInt)); Percent:=Pos('%',Header); if Percent>0 then Header:=Trim(Copy(Header,Percent+1,MaxInt)); Result.Description:=Header end end;
 except Result.Free; Result:=nil; raise end;
 finally Validator.Free; Params.Free end;
 Header:='';
 for I:=LineIndex-1 downto 0 do begin
 S:=Trim(Lines[I]); if S='' then Continue; if not StartsStr('%',S) then Break;
 if StartsStr('% Description:',S) then S:=Trim(Copy(S,15,MaxInt)) else S:=Trim(Copy(S,2,MaxInt));
 if Header='' then Header:=S else Header:=S+' '+Header;
 end;
 if Header<>'' then Result.Description:=Header;
end;
constructor TFunctionCatalog.Create;
begin Entries:=TObjectList.Create(True); Errors:=TStringList.Create; Categories:=TStringList.Create end;
destructor TFunctionCatalog.Destroy;
begin Categories.Free; Errors.Free; Entries.Free; inherited end;
function TFunctionCatalog.Find(const Name:string):TFunctionEntry;
var I:Integer;
begin Result:=nil; for I:=0 to Entries.Count-1 do if TFunctionEntry(Entries[I]).Name=Name then Exit(TFunctionEntry(Entries[I])) end;
procedure TFunctionCatalog.ReadFolder(const Folder:string);
begin ReadFolderTree(Folder,'User functions',0) end;
procedure TFunctionCatalog.ReadFolderTree(const Folder,Category:string; Depth:Integer);
var Search:TSearchRec; Files,Directories,Lines:TStringList; I,J,K,LastLine:Integer; Description,Body,Header,Path:string; M:TDocumentMetadata; E,Previous:TFunctionEntry; FileStream:TFileStream; Parsed:TObjectList; HiddenBlock:Boolean; Info:Stat;
begin
 if (Folder='') or not DirectoryExists(Folder) then Exit;
 if Depth>16 then begin Errors.Add(Folder+': subcategory depth exceeds 16.'); Exit end;
 if Categories.IndexOf(Category)<0 then Categories.Add(Category);
 Files:=TStringList.Create; Directories:=TStringList.Create; Lines:=TStringList.Create; Parsed:=TObjectList.Create(True);
 try
 if FindFirst(IncludeTrailingPathDelimiter(Folder)+'*',faAnyFile,Search)=0 then begin
 try repeat
 if (Search.Name='') or (Search.Name[1]='.') then Continue;
 Path:=IncludeTrailingPathDelimiter(Folder)+Search.Name;
 if (fpLStat(PChar(Path),Info)=0) and ((Info.st_mode and S_IFMT)=S_IFLNK) then Continue;
 if Search.Attr and faDirectory<>0 then Directories.Add(Search.Name)
 else if LowerCase(ExtractFileExt(Search.Name))='.calc' then Files.Add(Search.Name);
 until FindNext(Search)<>0 finally FindClose(Search) end;
 end;
 Files.Sort;
 for I:=0 to Files.Count-1 do begin
 Parsed.Clear;
 try
 FileStream:=TFileStream.Create(IncludeTrailingPathDelimiter(Folder)+Files[I],fmOpenRead or fmShareDenyWrite);
 try if FileStream.Size>1024*1024 then raise Exception.Create('Library file exceeds 1 MB') finally FileStream.Free end;
 Lines.LoadFromFile(IncludeTrailingPathDelimiter(Folder)+Files[I]); ReadMetadata(Lines.Text,M,Body,Header); if StartsStr(#$EF#$BB#$BF,Body) then Delete(Body,1,3); Lines.Text:=Body;
 J:=0; Description:='';
 while J<Lines.Count do begin
 Body:=Trim(Lines[J]);
 if Body='' then begin end
 else if StartsStr('%',Body) then begin
 if StartsStr('% Description:',Body) then Body:=Trim(Copy(Body,15,MaxInt)) else Body:=Trim(Copy(Body,2,MaxInt));
 if Description='' then Description:=Body else Description:=Description+' '+Body;
 end
 else if not IsCalculationBlockStart(Body,HiddenBlock) and (Body<>'<<') then begin
 E:=ExtractFunctionAtLine(Lines,J,LastLine); E.Category:=Category; E.FileName:=ExpandFileName(IncludeTrailingPathDelimiter(Folder)+Files[I]); if Description<>'' then E.Description:=Description;
 Parsed.Add(E); J:=LastLine; Description:='';
 end;
 Inc(J);
 end;
 for K:=0 to Parsed.Count-1 do begin E:=TFunctionEntry(Parsed[K]); Previous:=Find(E.Name); if Previous<>nil then Entries.Remove(Previous); Entries.Add(E.CopyEntry) end;
 except on Ex:Exception do Errors.Add(Files[I]+': '+Ex.Message) end;
 end;
 Directories.Sort;
 for I:=0 to Directories.Count-1 do ReadFolderTree(IncludeTrailingPathDelimiter(Folder)+Directories[I],Category+'/'+Directories[I],Depth+1);
 finally Parsed.Free; Lines.Free; Directories.Free; Files.Free end;
end;
procedure TFunctionCatalog.Reload(const SystemFolder,PersonalFolder:string);
begin Entries.Clear; Errors.Clear; Categories.Clear; Categories.Add('User functions'); AddBuiltins(Entries); ReadFolder(SystemFolder); if (PersonalFolder<>'') and (ExpandFileName(PersonalFolder)<>ExpandFileName(SystemFolder)) then ReadFolder(PersonalFolder) end;
function SaveLibraryFunction(Entry:TFunctionEntry; const Folder,Description:string; ReplaceExisting:Boolean):string;
var Handle:THandle; Data,Temporary:string; G:TGUID;
begin
 if Entry=nil then raise Exception.Create('No function was selected.'); ValidateName(Entry.Name);
 if Trim(Description)='' then raise Exception.Create('Enter a description for the function.');
 if not ForceDirectories(Folder) then raise Exception.Create('Could not create the user function folder.');
 Result:=IncludeTrailingPathDelimiter(Folder)+Entry.Name+'.calc';
 Data:='>>'+LineEnding+'% '+StringReplace(StringReplace(Trim(Description),#13,' ',[rfReplaceAll]),#10,' ',[rfReplaceAll])+LineEnding+Entry.Definition+LineEnding+'<<'+LineEnding;
 if FileExists(Result) and not ReplaceExisting then raise Exception.Create('A function file already exists.');
 if CreateGUID(G)<>0 then raise Exception.Create('Could not create a temporary function file.');
 Temporary:=IncludeTrailingPathDelimiter(Folder)+'.function-'+GUIDToString(G)+'.tmp';
 Handle:=fpOpen(PChar(Temporary),O_WRONLY or O_CREAT or O_EXCL,&666); if Handle=-1 then raise Exception.Create('Could not save the function; an existing file is never overwritten without confirmation.');
 try
 try if Data<>'' then if fpWrite(Handle,Data[1],Length(Data))<>Length(Data) then raise Exception.Create('Could not write the complete function file.') finally fpClose(Handle) end;
 if ReplaceExisting then begin if not RenameFile(Temporary,Result) then raise Exception.Create('Could not replace the saved function.') end
 else begin if fpLink(PChar(Temporary),PChar(Result))<>0 then raise Exception.Create('A destination file already exists or could not be created.'); end;
 finally DeleteFile(Temporary) end;
end;
function LibraryDeclarations:TStringList;
var Catalog:TFunctionCatalog; I:Integer; E:TFunctionEntry;
begin
 Result:=TStringList.Create; Result.CaseSensitive:=True; Catalog:=TFunctionCatalog.Create;
 try Catalog.Reload(SystemFunctionsDirectory,PersonalFunctionsDirectory);
 for I:=0 to Catalog.Entries.Count-1 do begin E:=TFunctionEntry(Catalog.Entries[I]); if E.IsUser then Result.Values[E.Name]:=E.Definition end;
 finally Catalog.Free end;
end;
end.
