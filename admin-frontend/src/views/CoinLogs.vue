<template>
  <div class="coin-logs">
    <el-card shadow="hover">
      <template #header>
        <div class="card-header">
          <span>平台币日志</span>
        </div>
      </template>
      
      <el-table :data="coinLogsList" style="width: 100%">
        <el-table-column prop="id" label="ID" width="80" />
        <el-table-column prop="userNickname" label="用户" />
        <el-table-column prop="coinChange" label="金额" width="100">
          <template #default="scope">
            <span v-if="scope.row.coinChange > 0" style="color: green">+{{ scope.row.coinChange }}</span>
            <span v-else style="color: red">{{ scope.row.coinChange }}</span>
          </template>
        </el-table-column>
        <el-table-column prop="afterCoin" label="余额" width="100" />
        <el-table-column prop="operateType" label="类型" width="120">
          <template #default="scope">
            <el-tag v-if="scope.row.operateType === 1" type="success">管理员充值</el-tag>
            <el-tag v-else-if="scope.row.operateType === 2" type="danger">管理员扣减</el-tag>
            <el-tag v-else-if="scope.row.operateType === 3" type="info">订单冻结</el-tag>
            <el-tag v-else-if="scope.row.operateType === 4" type="warning">订单退款</el-tag>
            <el-tag v-else-if="scope.row.operateType === 5" type="success">交易解冻</el-tag>
            <el-tag v-else type="info">其他</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="operator" label="操作人" width="120" />
        <el-table-column prop="createTime" label="时间" width="180" />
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
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import request from '../api/request'

const coinLogsList = ref([])
const total = ref(0)
const currentPage = ref(1)
const pageSize = ref(10)

const getCoinLogs = async () => {
  try {
    const response = await request.get('/admin/stat/coin/log/', {
      params: {
        page: currentPage.value,
        size: pageSize.value
      }
    })
    
    if (response.code === 200) {
      coinLogsList.value = response.data.list
      total.value = response.data.total
    }
  } catch (error) {
    console.error('获取平台币日志失败:', error)
  }
}

const handleSizeChange = (size) => {
  pageSize.value = size
  getCoinLogs()
}

const handleCurrentChange = (current) => {
  currentPage.value = current
  getCoinLogs()
}

onMounted(() => {
  getCoinLogs()
})
</script>

<style scoped>
.coin-logs {
  margin: 0;
  padding: 0;
}

.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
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