% Reference results from the installed GNU Octave, one expression/value pair per case.
for op = {"sum", "mean", "any", "all"}
  for data = {"[1 2;3 4]", "[0 2 -3;0 0 6]", "[0 3 -2]", "[2;0;5]", "3"}
    for dim = {"", ",1", ",2", ",3"}
      expr = [op{1}, "(", data{1}, dim{1}, ")"];
      result = double(eval(expr));
      printf("%s\n%s\n", expr, mat2str(result, 16));
    endfor
  endfor
endfor
