//  lenet参数

`ifndef LENET_CFG_VH
`define LENET_CFG_VH

// -------------------------------------------------------------
// 数值位宽约定 (与 nn_pkg_vh 保持一致)
// -------------------------------------------------------------
`define ACT_W   8
`define WGT_W   8
`define ACC_W   32
`define BIAS_W  32

`define NN_INT8_MIN   -128
`define NN_INT8_MAX   127
`define NN_INT32_MIN  -2147483648
`define NN_INT32_MAX  2147483647
`define NN_INT32_ZERO 0

// -------------------------------------------------------------
// 池化类型: 0=MAX, 1=AVG
// -------------------------------------------------------------
`define POOL_TYPE_MAX 0
`define POOL_TYPE_AVG 1
`define LENET_POOL_TYPE `POOL_TYPE_MAX

// -------------------------------------------------------------
// 网络输入
// -------------------------------------------------------------
`define LENET_IN_C   1
`define LENET_IN_H   32
`define LENET_IN_W   32
`define LENET_IN_ELEMS (1*32*32)          // 1024

// -------------------------------------------------------------
// CONV1: IC=1 OC=6 K=5 IH=32 IW=32 -> OH=28 OW=28
// -------------------------------------------------------------
`define CONV1_IC   1
`define CONV1_OC   6
`define CONV1_K    5
`define CONV1_S    1
`define CONV1_P    0
`define CONV1_IH   32
`define CONV1_IW   32
`define CONV1_OH   28          // 32 - 5 + 1
`define CONV1_OW   28
`define CONV1_ELEMS (6*28*28)  // 4704

// -------------------------------------------------------------
// POOL1: C=6 28x28 -> 14x14, 2x2 S=2
// -------------------------------------------------------------
`define POOL1_C     6
`define POOL1_K     2
`define POOL1_S     2
`define POOL1_IH    28
`define POOL1_IW    28
`define POOL1_OH    14        // 28 / 2
`define POOL1_OW    14
`define POOL1_ELEMS (6*14*14) // 1176

// -------------------------------------------------------------
// CONV2: IC=6 OC=16 K=5 IH=14 IW=14 -> OH=10 OW=10
// -------------------------------------------------------------
`define CONV2_IC   6
`define CONV2_OC   16
`define CONV2_K    5
`define CONV2_S    1
`define CONV2_P    0
`define CONV2_IH   14
`define CONV2_IW   14
`define CONV2_OH   10        // 14 - 5 + 1
`define CONV2_OW   10
`define CONV2_ELEMS (16*10*10) // 1600

// -------------------------------------------------------------
// POOL2: C=16 10x10 -> 5x5, 2x2 S=2
// -------------------------------------------------------------
`define POOL2_C     16
`define POOL2_K     2
`define POOL2_S     2
`define POOL2_IH    10
`define POOL2_IW    10
`define POOL2_OH    5          // 10 / 2
`define POOL2_OW    5
`define POOL2_ELEMS (16*5*5)   // 400

// -------------------------------------------------------------
// FC1: IN=400 OUT=120
// -------------------------------------------------------------
`define FC1_IN    400         // = POOL2_C * POOL2_OH * POOL2_OW
`define FC1_OUT   120
`define FC1_ELEMS 120

// -------------------------------------------------------------
// FC2: IN=120 OUT=84
// -------------------------------------------------------------
`define FC2_IN    120
`define FC2_OUT   84
`define FC2_ELEMS 84

// -------------------------------------------------------------
// FC3: IN=84 OUT=10
// -------------------------------------------------------------
`define FC3_IN    84
`define FC3_OUT   10
`define FC3_ELEMS 10

`define LENET_NUM_CLASSES 10
`define LENET_OUT_ELEMS   10

// -------------------------------------------------------------
// 各层参数量 (权重 + 偏置), 供 ROM/DDR 地址分配参考
// -------------------------------------------------------------
`define CONV1_W_NUM   (6*1*5*5)      // 150
`define CONV1_B_NUM   6
`define CONV1_P_NUM   (150 + 6)      // 156

`define CONV2_W_NUM   (16*6*5*5)     // 2400
`define CONV2_B_NUM   16
`define CONV2_P_NUM   (2400 + 16)    // 2416

`define FC1_W_NUM     (400*120)      // 48000
`define FC1_B_NUM     120
`define FC1_P_NUM     (48000 + 120)  // 48120

`define FC2_W_NUM     (120*84)       // 10080
`define FC2_B_NUM     84
`define FC2_P_NUM     (10080 + 84)   // 10164

`define FC3_W_NUM     (84*10)        // 840
`define FC3_B_NUM     10
`define FC3_P_NUM     (840 + 10)     // 850

`define LENET_TOTAL_P_NUM (156 + 2416 + 48120 + 10164 + 850) // 61706

// -------------------------------------------------------------
// 各层输出缓冲区元素数, 供 SRAM/BRAM 例化使用
// -------------------------------------------------------------
`define BUF_CONV1_DEPTH `CONV1_ELEMS
`define BUF_POOL1_DEPTH `POOL1_ELEMS
`define BUF_CONV2_DEPTH `CONV2_ELEMS
`define BUF_POOL2_DEPTH `POOL2_ELEMS
`define BUF_FC1_DEPTH   `FC1_ELEMS
`define BUF_FC2_DEPTH   `FC2_ELEMS
`define BUF_FC3_DEPTH   `FC3_ELEMS

`endif // LENET_CFG_VH