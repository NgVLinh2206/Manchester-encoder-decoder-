# Manchester-encoder-decoder-
Manchester Encoder/Decoder truyền dữ liệu trên  trên FPGA Arty A7-35T.


Đề tài cá nhân kết thúc học phần Thực Tập Cơ Sở 2.
Thiết kế bộ mã hóa và giải mã Manchester bằng VHDL, chạy trên kit Digilent Arty A7-35T (Vivado 2022.2). Máy tính gửi dữ liệu qua UART, dữ liệu đi qua bộ mã hóa và bộ giải mã Manchester rồi được gửi trả về máy tính.

```
PC --UART--> uart_rx --> manchester_encoder --> manchester_decoder --> uart_tx_fifo --UART--> PC
```

## Thông số

- Clock 100 MHz, UART 115200 baud 8N1
- Manchester 200 kbit/s, quy ước G.E. Thomas (bit 0: thấp→cao, bit 1: cao→thấp)
- Khung 9 bit: 1 bit start + 8 bit dữ liệu (MSB trước)
- Reset bất đồng bộ, tích cực mức thấp (`rst_n`)

## Cấu trúc thư mục

```
BaoCao/                               Báo cáo đề tài (PDF)

TTCS2_CuoiKy/
  TTCS2_CuoiKy.xpr                    Project Vivado (mở file này)
  TTCS2_CuoiKy.srcs/
    sources_1/new/                    Mã VHDL
      uart_rx.vhd                     UART thu
      manchester_encoder.vhd          Bộ mã hóa Manchester
      manchester_decoder.vhd          Bộ giải mã Manchester
      uart_tx_fifo.vhd                UART phát có FIFO 16 byte
      uart_tx.vhd                     UART phát cơ bản (không dùng trong Block Design)
    sources_1/bd/design_1/            Block Design: 4 khối + ILA
    sim_1/new/                        Testbench
      tb_manchester_encoder.vhd
      tb_manchester_decoder.vhd
      tb_system.vhd                   Testbench tổng (chuỗi HELLO)
    constrs_1/new/Constrains.xdc      Gán chân và clock
```

Xem nhanh mã nguồn: `TTCS2_CuoiKy/TTCS2_CuoiKy.srcs/sources_1/new/`.

## Cách chạy

**Mô phỏng:** mở `TTCS2_CuoiKy.xpr` bằng Vivado 2022.2, đặt `tb_system` làm top của Simulation, chạy Behavioral Simulation 1 ms. Tcl Console in `HELLO OK` là đạt.

**Trên kit:** Generate Bitstream rồi nạp lên Arty A7-35T. Mở Hercules (hoặc Tera Term) chọn cổng COM của Arty, 115200 baud, 8N1, gửi `HELLO` và nhận lại đúng `HELLO`. Đường Manchester quan sát bằng ILA (trigger: `uart_rx/data_valid`).

## Kết quả

- Mô phỏng: `HELLO OK`.
 - <img width="1696" height="902" alt="image" src="https://github.com/user-attachments/assets/3fb43985-26bf-4e27-801b-75434db93b30" />
- Trên kit: nhận lại đúng `HELLO` và chuỗi 17 ký tự gửi liên tục.
 - <img width="1595" height="862" alt="image" src="https://github.com/user-attachments/assets/5a156a10-d590-4398-94d9-8774e53c5717" />
  - <img width="1607" height="912" alt="image" src="https://github.com/user-attachments/assets/b5af8ebc-8870-448f-94bd-b545c27e9a6b" />
- Timing đạt ở 100 MHz (WNS 4,066 ns); tài nguyên gồm cả ILA: 1567 LUT, 2396 FF, 11 BRAM.


## Báo cáo

Báo cáo đầy đủ của đề tài (PDF): BaoCao/BaoCao_Manchester_Encoder_Decoder.pdf


## Tác giả

- Nguyễn Văn Linh - DT070230 
- Học phần: Thực tập cơ sở 2 — Học viện Kỹ thuật Mật mã
- GVHD: ThS. Nguyễn Thanh Ngọc
