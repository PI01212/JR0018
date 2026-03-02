<template>
  <div class="orders">
    <el-card shadow="hover">
      <template #header>
        <div class="card-header">
          <span>订单管理</span>
        </div>
      </template>
      
      <el-table :data="ordersList" style="width: 100%">
        <el-table-column prop="id" label="订单号" />
        <el-table-column prop="buyerNickname" label="买家" />
        <el-table-column prop="sellerNickname" label="卖家" />
        <el-table-column prop="bookTitle" label="图书" />
        <el-table-column prop="orderCoin" label="价格" width="100" />
        <el-table-column prop="orderStatus" label="状态" width="120">
          <template #default="scope">
            <el-tag v-if="scope.row.orderStatus === 0" type="info">待付款</el-tag>
            <el-tag v-else-if="scope.row.orderStatus === 1" type="warning">待发货</el-tag>
            <el-tag v-else-if="scope.row.orderStatus === 2" type="primary">待收货</el-tag>
            <el-tag v-else-if="scope.row.orderStatus === 5" type="success">待评论</el-tag>
            <el-tag v-else-if="scope.row.orderStatus === 3" type="success">已完成</el-tag>
            <el-tag v-else type="danger">已取消</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="createTime" label="创建时间" width="180" />
        <el-table-column label="操作" width="120">
          <template #default="scope">
            <el-button type="primary" size="small" @click="openEditDialog(scope.row)">编辑</el-button>
          </template>
        </el-table-column>
      </el-table>
      
      <div class="pagination" v-if="total > 0">
        <el-pagination
          v-model:current-page="currentPage"
          v-model:page-size="pageSize"
          :page-sizes="[10, 20, 50, 100]"
          layout="total, sizes, prev, pager, next, jumper"
          :total="total"
          @size-change="handleSizeChange"
          @current-change="handleCurrentChange"
        />
      </div>
    </el-card>
    
    <!-- 编辑订单对话框 -->
    <el-dialog v-model="dialogVisible" title="编辑订单" width="500px">
      <el-form :model="orderForm" :rules="rules" ref="orderFormRef" label-width="100px">
        <el-form-item label="订单号">
          <el-input v-model="orderForm.id" disabled></el-input>
        </el-form-item>
        <el-form-item label="买家">
          <el-input v-model="orderForm.buyerNickname" disabled></el-input>
        </el-form-item>
        <el-form-item label="卖家">
          <el-input v-model="orderForm.sellerNickname" disabled></el-input>
        </el-form-item>
        <el-form-item label="图书">
          <el-input v-model="orderForm.bookTitle" disabled></el-input>
        </el-form-item>
        <el-form-item label="价格">
          <el-input v-model="orderForm.orderCoin" disabled></el-input>
        </el-form-item>
        <el-form-item label="状态" prop="orderStatus">
          <el-select v-model="orderForm.orderStatus" placeholder="请选择订单状态">
            <el-option label="待付款" value="0"></el-option>
            <el-option label="待发货" value="1"></el-option>
            <el-option label="待收货" value="2"></el-option>
            <el-option label="待评论" value="5"></el-option>
            <el-option label="已完成" value="3"></el-option>
            <el-option label="已取消" value="4"></el-option>
          </el-select>
        </el-form-item>
      </el-form>
      <template #footer>
        <span class="dialog-footer">
          <el-button @click="dialogVisible = false">取消</el-button>
          <el-button type="primary" @click="saveOrder">确定</el-button>
        </span>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import request from '../api/request'
import { ElMessage } from 'element-plus'

const ordersList = ref([])
const total = ref(0)
const currentPage = ref(1)
const pageSize = ref(10)

// 编辑订单对话框相关
const dialogVisible = ref(false)
const orderFormRef = ref(null)
const orderForm = ref({
  id: '',
  buyerNickname: '',
  sellerNickname: '',
  bookTitle: '',
  orderCoin: 0,
  orderStatus: 0
})

const rules = {
  orderStatus: [
    { required: true, message: '请选择订单状态', trigger: 'blur' }
  ]
}

const getOrders = async () => {
  try {
    const response = await request.get('/admin/order/list/', {
      params: {
        page: currentPage.value,
        size: pageSize.value
      }
    })
    
    if (response.code === 200) {
      ordersList.value = response.data.list
      total.value = response.data.total
    }
  } catch (error) {
    console.error('获取订单列表失败:', error)
  }
}

const handleSizeChange = (size) => {
  pageSize.value = size
  getOrders()
}

const handleCurrentChange = (current) => {
  currentPage.value = current
  getOrders()
}

const openEditDialog = (row) => {
  orderForm.value = {
    id: row.id,
    buyerNickname: row.buyerNickname,
    sellerNickname: row.sellerNickname,
    bookTitle: row.bookTitle,
    orderCoin: row.orderCoin,
    orderStatus: row.orderStatus
  }
  dialogVisible.value = true
}

const saveOrder = async () => {
  if (!orderFormRef.value) return
  
  await orderFormRef.value.validate(async (valid) => {
    if (valid) {
      try {
        const response = await request.put(`/admin/order/intervene/${orderForm.value.id}/`, {
          orderStatus: parseInt(orderForm.value.orderStatus)
        })
        
        if (response.code === 200) {
          dialogVisible.value = false
          getOrders()
          ElMessage.success('编辑成功')
        } else {
          ElMessage.error(response.msg || '操作失败')
        }
      } catch (error) {
        console.error('保存订单失败:', error)
        ElMessage.error('保存失败，请检查网络连接')
      }
    }
  })
}

onMounted(() => {
  getOrders()
})
</script>

<style scoped>
.orders {
  margin: 0;
  padding: 0;
}

.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin: 0;
  padding: 0;
}

.dialog-footer {
  width: 100%;
  display: flex;
  justify-content: flex-end;
}

.pagination {
  margin-top: 20px;
  display: flex;
  justify-content: flex-end;
  margin: 20px 0 0 0;
  padding: 0;
  width: 100%;
}

.el-table {
  width: 100%;
}

.el-table__body-wrapper {
  max-height: calc(100vh - 240px);
  overflow-y: auto;
}
</style>