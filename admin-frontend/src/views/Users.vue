<template>
  <div class="users">
    <el-card shadow="hover">
      <template #header>
        <div class="card-header">
          <span>用户管理</span>
          <div class="search-form">
            <el-input
              v-model="searchKeyword"
              placeholder="搜索用户名或昵称"
              style="width: 300px"
              @keyup.enter="handleSearch"
            >
              <template #append>
                <el-button @click="handleSearch"><el-icon><Search /></el-icon></el-button>
              </template>
            </el-input>
          </div>
        </div>
      </template>
      
      <el-table :data="usersList" style="width: 100%">
        <el-table-column prop="id" label="ID" width="80" />
        <el-table-column prop="username" label="用户名" />
        <el-table-column prop="nickname" label="昵称" />
        <el-table-column prop="school" label="学校" />
        <el-table-column prop="platformCoin" label="平台币" width="100" />
        <el-table-column prop="isActive" label="状态" width="100">
          <template #default="scope">
            <el-tag v-if="scope.row.isActive" type="success">正常</el-tag>
            <el-tag v-else type="danger">禁用</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="isSuperuser" label="是否管理员" width="120">
          <template #default="scope">
            <el-tag v-if="scope.row.isSuperuser" type="success">是</el-tag>
            <el-tag v-else type="info">否</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="createTime" label="注册时间" width="180" />
        <el-table-column label="操作" width="240">
          <template #default="scope">
            <el-button type="primary" size="small" @click="openEditDialog(scope.row)">编辑</el-button>
            <el-button type="warning" size="small" @click="openAssetDialog(scope.row)">修改资产</el-button>
            <el-button type="danger" size="small" @click="deleteUser(scope.row.id, scope.row.isActive)">
              {{ scope.row.isActive ? '禁用' : '启用' }}
            </el-button>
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
    
    <!-- 编辑用户对话框 -->
    <el-dialog v-model="editDialogVisible" :title="editDialogTitle" width="500px">
      <el-form :model="userForm" :rules="rules" ref="userFormRef" label-width="80px">
        <el-form-item label="用户名" prop="username">
          <el-input v-model="userForm.username" placeholder="请输入用户名" disabled></el-input>
        </el-form-item>
        <el-form-item label="昵称" prop="nickname">
          <el-input v-model="userForm.nickname" placeholder="请输入昵称"></el-input>
        </el-form-item>
        <el-form-item label="学校" prop="school">
          <el-input v-model="userForm.school" placeholder="请输入学校"></el-input>
        </el-form-item>
        <el-form-item label="状态">
          <el-switch v-model="userForm.isActive" active-text="正常" inactive-text="禁用"></el-switch>
        </el-form-item>
        <el-form-item label="是否管理员">
          <el-switch v-model="userForm.isSuperuser" active-text="是" inactive-text="否"></el-switch>
        </el-form-item>
      </el-form>
      <template #footer>
        <span class="dialog-footer">
          <el-button @click="editDialogVisible = false">取消</el-button>
          <el-button type="primary" @click="saveUser">确定</el-button>
        </span>
      </template>
    </el-dialog>
    
    <!-- 修改用户资产对话框 -->
    <el-dialog v-model="assetDialogVisible" title="修改用户资产" width="500px">
      <el-form :model="assetForm" :rules="assetRules" ref="assetFormRef" label-width="80px">
        <el-form-item label="用户名" prop="username">
          <el-input v-model="assetForm.username" placeholder="请输入用户名" disabled></el-input>
        </el-form-item>
        <el-form-item label="当前平台币">
          <el-input v-model="assetForm.currentCoin" placeholder="当前平台币" disabled></el-input>
        </el-form-item>
        <el-form-item label="操作类型">
          <el-radio-group v-model="assetForm.operateType">
            <el-radio label="1">增加</el-radio>
            <el-radio label="2">减少</el-radio>
          </el-radio-group>
        </el-form-item>
        <el-form-item label="金额" prop="amount">
          <el-input-number v-model="assetForm.amount" :min="0" placeholder="请输入金额"></el-input-number>
        </el-form-item>
        <el-form-item label="备注" prop="remark">
          <el-input v-model="assetForm.remark" placeholder="请输入备注"></el-input>
        </el-form-item>
      </el-form>
      <template #footer>
        <span class="dialog-footer">
          <el-button @click="assetDialogVisible = false">取消</el-button>
          <el-button type="primary" @click="saveAsset">确定</el-button>
        </span>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import request from '../api/request'
import { ElMessage } from 'element-plus'
import { Search } from '@element-plus/icons-vue'

const usersList = ref([])
const total = ref(0)
const currentPage = ref(1)
const pageSize = ref(10)
const searchKeyword = ref('')

// 编辑对话框相关
const editDialogVisible = ref(false)
const editDialogTitle = ref('编辑用户')
const userFormRef = ref(null)
const userForm = ref({
  id: '',
  username: '',
  nickname: '',
  school: '',
  isActive: true,
  isSuperuser: false
})

const rules = {
  nickname: [
    { required: true, message: '请输入昵称', trigger: 'blur' }
  ]
}

// 资产修改对话框相关
const assetDialogVisible = ref(false)
const assetFormRef = ref(null)
const assetForm = ref({
  userId: '',
  username: '',
  currentCoin: 0,
  operateType: '1', // 1: 增加, 2: 减少
  amount: 0,
  remark: ''
})

const assetRules = {
  amount: [
    { required: true, message: '请输入金额', trigger: 'blur' },
    { type: 'number', min: 1, message: '金额必须大于0', trigger: 'blur' }
  ]
}

const getUsers = async () => {
  try {
    const response = await request.get('/admin/user/list/', {
      params: {
        page: currentPage.value,
        size: pageSize.value,
        keyword: searchKeyword.value
      }
    })
    
    if (response.code === 200) {
      usersList.value = response.data.list
      total.value = response.data.total
    }
  } catch (error) {
    console.error('获取用户列表失败:', error)
  }
}

const handleSearch = () => {
  currentPage.value = 1
  getUsers()
}

const handleSizeChange = (size) => {
  pageSize.value = size
  getUsers()
}

const handleCurrentChange = (current) => {
  currentPage.value = current
  getUsers()
}

const openEditDialog = (row) => {
  editDialogTitle.value = '编辑用户'
  userForm.value = {
    id: row.id,
    username: row.username,
    nickname: row.nickname,
    school: row.school,
    isActive: row.isActive,
    isSuperuser: row.isSuperuser
  }
  editDialogVisible.value = true
}

const saveUser = async () => {
  if (!userFormRef.value) return
  
  await userFormRef.value.validate(async (valid) => {
    if (valid) {
      try {
        // 更新用户信息
        const response = await request.put(`/admin/user/disable/${userForm.value.id}/`, {
          nickname: userForm.value.nickname,
          school: userForm.value.school,
          isActive: userForm.value.isActive,
          isSuperuser: userForm.value.isSuperuser
        })
        
        if (response.code === 200) {
          editDialogVisible.value = false
          getUsers()
          ElMessage.success('编辑成功')
        } else {
          ElMessage.error(response.msg || '操作失败')
        }
      } catch (error) {
        console.error('保存用户失败:', error)
        ElMessage.error('保存失败，请检查网络连接')
      }
    }
  })
}

const openAssetDialog = (row) => {
  assetForm.value = {
    userId: row.id,
    username: row.username,
    currentCoin: row.platformCoin,
    operateType: '1',
    amount: 0,
    remark: ''
  }
  assetDialogVisible.value = true
}

const saveAsset = async () => {
  if (!assetFormRef.value) return
  
  await assetFormRef.value.validate(async (valid) => {
    if (valid) {
      try {
        const coinChange = assetForm.value.operateType === '1' ? assetForm.value.amount : -assetForm.value.amount
        const response = await request.put(`/admin/user/coin/edit/${assetForm.value.userId}/`, {
          coinChange: coinChange,
          remark: assetForm.value.remark
        })
        
        if (response.code === 200) {
          assetDialogVisible.value = false
          getUsers()
          ElMessage.success('操作成功')
        } else {
          ElMessage.error(response.msg || '操作失败')
        }
      } catch (error) {
        console.error('修改资产失败:', error)
        ElMessage.error('操作失败，请检查网络连接')
      }
    }
  })
}

const deleteUser = async (id, isActive) => {
  try {
    const response = await request.put(`/admin/user/disable/${id}/`, {
      isActive: !isActive
    })
    
    if (response.code === 200) {
      getUsers()
      ElMessage.success(isActive ? '禁用成功' : '启用成功')
    } else {
      ElMessage.error(response.msg || '操作失败')
    }
  } catch (error) {
    console.error('修改用户状态失败:', error)
    ElMessage.error('操作失败，请检查网络连接')
  }
}

onMounted(() => {
  getUsers()
})
</script>

<style scoped>
.users {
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

.search-form {
  display: flex;
  align-items: center;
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