// Комбинационная схема. Бит n карты occupied соответствует клетке n.
module step(input [7:0] head, input [1:0] dir, input [255:0] occupied,
            output [7:0] dest, output crash);
  // По четыре бита на координату. Пятый бит отмечает выход за край
  // при переходах 15 → 16 и 0 → 31 (минус один в пяти битах).
  wire [4:0] x = {1'b0, head[3:0]} + (dir == 0) - (dir == 2);
  wire [4:0] y = {1'b0, head[7:4]} + (dir == 1) - (dir == 3);
  assign dest = {y[3:0], x[3:0]};
  assign crash = x[4] | y[4] | occupied[dest];
endmodule

`ifdef TERMINAL
// Только для симуляции. Читаем со стандартного ввода пару десятичных чисел
// и шестнадцатеричную карту. Даём сигналам установиться перед чтением.
module terminal;
  reg [7:0] head;
  reg [1:0] dir;
  reg [255:0] occupied;
  wire [7:0] dest;
  wire crash;
  step circuit(head, dir, occupied, dest, crash);
  initial while ($fscanf(32'h80000000, "%d %d %h", head, dir, occupied) == 3) begin
    #1;
    if (crash) $display("-1");
    else $display("%d", dest);
    $fflush();
  end
endmodule
`endif
