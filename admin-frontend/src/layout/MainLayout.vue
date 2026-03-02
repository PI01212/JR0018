<template>
  <div class="admin-layout">
    <!-- 左侧菜单栏 -->
    <div class="sidebar">
      <div class="sidebar-header">
        <h1>后台管理系统</h1>
      </div>
      <el-menu
        :default-active="activeMenu"
        class="sidebar-menu"
        router
        :unique-opened="true"
      >
        <el-menu-item index="/dashboard">
          <el-icon><House /></el-icon>
          <span>首页</span>
        </el-menu-item>
        <el-menu-item index="/dashboard/users">
          <el-icon><User /></el-icon>
          <span>用户管理</span>
        </el-menu-item>
        <el-menu-item index="/dashboard/books">
          <el-icon><Document /></el-icon>
          <span>图书管理</span>
        </el-menu-item>
        <el-menu-item index="/dashboard/orders">
          <el-icon><ShoppingCart /></el-icon>
          <span>订单管理</span>
        </el-menu-item>
        <el-menu-item index="/dashboard/categories">
          <el-icon><Collection /></el-icon>
          <span>分类管理</span>
        </el-menu-item>
        <el-menu-item index="/dashboard/tags">
          <el-icon><Collection /></el-icon>
          <span>标签管理</span>
        </el-menu-item>
        <el-menu-item index="/dashboard/banners">
          <el-icon><Picture /></el-icon>
          <span>轮播图管理</span>
        </el-menu-item>
        <el-menu-item index="/dashboard/coin-logs">
          <el-icon><Money /></el-icon>
          <span>平台币日志</span>
        </el-menu-item>
      </el-menu>
      <div class="sidebar-footer">
        <el-button type="primary" @click="logout" style="width: 100%;">退出登录</el-button>
      </div>
    </div>
    
    <!-- 右侧内容区 -->
    <div class="main-content">
      <div class="header">
        <div class="header-title">
          <h2>{{ pageTitle }}</h2>
        </div>
        <div class="header-user">
          <span>{{ username }}</span>
        </div>
      </div>
      <div class="content">
        <router-view></router-view>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { House, User, Document, ShoppingCart, Collection, Money, Picture } from '@element-plus/icons-vue'

const route = useRoute()
const router = useRouter()
const username = ref('管理员')

const activeMenu = computed(() => {
  return route.path
})

const pageTitle = computed(() => {
  const titles = {
    '/dashboard': '首页',
    '/dashboard/users': '用户管理',
    '/dashboard/books': '图书管理',
    '/dashboard/orders': '订单管理',
    '/dashboard/categories': '分类管理',
    '/dashboard/tags': '标签管理',
    '/dashboard/banners': '轮播图管理',
    '/dashboard/coin-logs': '平台币日志'
  }
  return titles[route.path] || '后台管理'
})

const logout = () => {
  localStorage.removeItem('token')
  router.push('/login')
}

onMounted(() => {
  // 可以在这里获取用户信息
  const userInfo = localStorage.getItem('userInfo')
  if (userInfo) {
    try {
      const info = JSON.parse(userInfo)
      username.value = info.username || '管理员'
    } catch (e) {
      console.error('解析用户信息失败:', e)
    }
  }
})
</script>

<style scoped>
.admin-layout {
  display: flex;
  height: 100vh;
  width: 100%;
  min-width: 1200px;
  overflow: hidden;
  background-color: #f5f7fa;
}

.sidebar {
  width: 280px;
  background-color: #303133;
  color: #fff;
  display: flex;
  flex-direction: column;
  position: fixed;
  left: 0;
  top: 0;
  height: 100vh;
  z-index: 999;
  box-shadow: 2px 0 8px rgba(0, 0, 0, 0.1);
  margin: 0;
  padding: 0;
}

.sidebar-header {
  padding: 24px;
  border-bottom: 1px solid #404040;
  margin: 0;
}

.sidebar-header h1 {
  margin: 0;
  font-size: 20px;
  text-align: center;
  font-weight: 600;
}

.sidebar-menu {
  flex: 1;
  border-right: none;
  padding: 20px 0;
  margin: 0;
}

.sidebar-menu .el-menu-item {
  height: 60px;
  line-height: 60px;
  font-size: 16px;
  margin: 0 10px;
  border-radius: 8px;
  margin-bottom: 8px;
}

.sidebar-menu .el-menu-item .el-icon {
  font-size: 20px;
  margin-right: 12px;
}

.sidebar-footer {
  padding: 24px;
  border-top: 1px solid #404040;
  margin: 0;
}

.sidebar-footer .el-button {
  height: 48px;
  font-size: 16px;
  width: 100%;
  margin: 0;
}

.main-content {
  flex: 1;
  margin-left: 280px;
  display: flex;
  flex-direction: column;
  background-color: #f5f7fa;
  overflow: hidden;
  min-height: 100vh;
  width: calc(100% - 280px);
  margin-top: 0;
  padding-top: 0;
}

.header {
  height: 80px;
  background-color: #fff;
  border-bottom: 1px solid #e4e7ed;
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 0 40px;
  position: fixed;
  top: 0;
  right: 0;
  left: 280px;
  z-index: 1000;
  box-shadow: 0 2px 4px rgba(0, 0, 0, 0.05);
  width: calc(100% - 280px);
  margin: 0;
  border-radius: 0;
}

.content {
  flex: 1;
  padding: 0;
  overflow-y: auto;
  min-height: 100vh;
  width: 100%;
  padding-top: 80px;
  margin: 0;
}

.header-user {
  font-size: 16px;
  color: #606266;
  font-weight: 500;
  margin: 0;
}

/* 卡片hover效果 */
.el-card {
  transition: all 0.3s ease;
  border-radius: 8px;
  overflow: hidden;
  margin: 0;
  border: 1px solid #e4e7ed;
  width: 100%;
  height: calc(100vh - 80px);
  display: flex;
  flex-direction: column;
}

.el-card:hover {
  box-shadow: 0 4px 16px rgba(0, 0, 0, 0.12);
  transform: translateY(-2px);
}

.el-card__body {
  flex: 1;
  overflow-y: auto;
  padding: 20px;
}

.el-card__header {
  padding: 15px 20px;
  border-bottom: 1px solid #e4e7ed;
}

/* 滚动条样式 */
.content::-webkit-scrollbar {
  width: 8px;
}

.content::-webkit-scrollbar-track {
  background: #f1f1f1;
  border-radius: 4px;
}

.content::-webkit-scrollbar-thumb {
  background: #c1c1c1;
  border-radius: 4px;
}

.content::-webkit-scrollbar-thumb:hover {
  background: #a8a8a8;
}
</style>