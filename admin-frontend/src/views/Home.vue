<template>
  <div class="home">
    <el-card shadow="hover">
      <template #header>
        <div class="card-header">
          <span>系统概览</span>
        </div>
      </template>
      <div class="stats-container">
        <el-statistic :value="userCount" title="用户总数" />
        <el-statistic :value="bookCount" title="图书总数" />
        <el-statistic :value="orderCount" title="订单总数" />
        <el-statistic :value="categoryCount" title="分类总数" />
      </div>
    </el-card>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import request from '../api/request'

const userCount = ref(0)
const bookCount = ref(0)
const orderCount = ref(0)
const categoryCount = ref(0)

const getStats = async () => {
  try {
    console.log('Getting stats with token:', localStorage.getItem('token') ? localStorage.getItem('token').substring(0, 20) + '...' : 'null')
    const response = await request.get('/admin/stat/overview/')
    console.log('Stats response:', response)
    if (response.code === 200) {
      userCount.value = response.data.userCount
      bookCount.value = response.data.bookCount
      orderCount.value = response.data.orderCount
      categoryCount.value = 0 // 暂时使用0，因为后端接口没有返回分类数量
    }
  } catch (error) {
    console.error('获取统计数据失败:', error)
    // 检查错误详情
    if (error.response) {
      console.error('Error response:', error.response)
    }
  }
}

onMounted(() => {
  getStats()
})
</script>

<style scoped>
.home {
  margin: 0;
  padding: 0;
  width: 100%;
}

.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin: 0;
  padding: 0;
}

.stats-container {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 20px;
  width: 100%;
  height: calc(100% - 60px);
  padding: 20px 0;
}

/* 统计卡片样式 */
.el-statistic {
  background-color: #f5f7fa;
  border-radius: 8px;
  padding: 30px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.08);
  border: 1px solid #e4e7ed;
  transition: all 0.3s ease;
  width: 100%;
  height: 100%;
  display: flex;
  flex-direction: column;
  justify-content: center;
  align-items: center;
}

.el-statistic:hover {
  box-shadow: 0 4px 16px rgba(0, 0, 0, 0.12);
  transform: translateY(-2px);
}

.el-statistic__title {
  font-size: 16px;
  font-weight: 500;
  color: #606266;
  margin-bottom: 15px;
}

.el-statistic__content {
  font-size: 36px;
  font-weight: 600;
  color: #303133;
  margin-bottom: 10px;
}

.el-statistic__suffix {
  font-size: 16px;
  color: #909399;
}
</style>