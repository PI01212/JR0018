<template>
  <div class="login-container">
    <div class="login-form">
      <h2>管理员登录</h2>
      <el-form :model="loginForm" :rules="rules" ref="loginFormRef" label-width="80px">
        <el-form-item label="用户名" prop="username">
          <el-input v-model="loginForm.username" placeholder="请输入用户名"></el-input>
        </el-form-item>
        <el-form-item label="密码" prop="password">
          <el-input v-model="loginForm.password" type="password" placeholder="请输入密码"></el-input>
        </el-form-item>
        <el-form-item>
          <el-button type="primary" @click="login" style="width: 100%;">登录</el-button>
        </el-form-item>
      </el-form>
    </div>
  </div>
</template>

<script setup>
import { ref, reactive } from 'vue'
import { useRouter } from 'vue-router'
import request from '../api/request'

const router = useRouter()
const loginFormRef = ref(null)
const loginForm = reactive({
  username: '',
  password: ''
})

const rules = {
  username: [
    { required: true, message: '请输入用户名', trigger: 'blur' }
  ],
  password: [
    { required: true, message: '请输入密码', trigger: 'blur' }
  ]
}

const login = async () => {
  if (!loginFormRef.value) return
  
  await loginFormRef.value.validate(async (valid) => {
    if (valid) {
      try {
        // 清空之前可能存在的无效token
        localStorage.removeItem('token')
        sessionStorage.removeItem('token')
        
        const response = await request.post('/client/user/login/admin/', {
          username: loginForm.username,
          password: loginForm.password
        })
        
        console.log('Login response:', response)
        
        if (response.code === 200) {
          const userInfo = {
            ...response.data,
            isSuperuser: true
          }
          localStorage.setItem('token', response.data.token)
          localStorage.setItem('userInfo', JSON.stringify(userInfo))
          console.log('Token stored:', response.data.token.substring(0, 20) + '...')
          // 跳转到首页
          router.push('/dashboard')
        } else {
          alert(response.msg || '登录失败')
        }
      } catch (error) {
        console.error('登录失败:', error)
        alert('登录失败，请检查网络连接')
      }
    }
  })
}
</script>

<style scoped>
.login-container {
  display: flex;
  justify-content: center;
  align-items: center;
  height: 100vh;
  background-color: #f5f7fa;
  min-width: 1200px;
  max-width: 1600px;
  margin: 0 auto;
}

.login-form {
  width: 500px;
  padding: 60px;
  background-color: #fff;
  border-radius: 12px;
  box-shadow: 0 4px 20px rgba(0, 0, 0, 0.15);
  border: 1px solid #e4e7ed;
}

.login-form h2 {
  text-align: center;
  margin-bottom: 40px;
  color: #303133;
  font-size: 28px;
  font-weight: 600;
}

.login-form .el-form-item {
  margin-bottom: 24px;
}

.login-form .el-form-item__label {
  font-size: 16px;
  color: #606266;
  font-weight: 500;
}

.login-form .el-input {
  height: 50px;
}

.login-form .el-input__wrapper {
  font-size: 16px;
  border-radius: 8px;
}

.login-form .el-button {
  height: 50px;
  font-size: 18px;
  font-weight: 600;
  border-radius: 8px;
  margin-top: 20px;
}
</style>