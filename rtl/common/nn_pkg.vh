//  int8/int32、requant数值约定

`ifndef NN_PKG_VH
`define NN_PKG_VH

`define NN_INT8_MIN -128
`define NN_INT8_MAX 127
`define NN_INT32_MIN -2147483648
`define NN_INT32_MAX 2147483647
`define NN_INT32_ZERO 0

`define ACT_W = 8
`define WGT_W = 8
`define ACC_W = 32

`endif