<template>
  <div class="tags">
    <el-card shadow="hover">
      <template #header>
        <div class="card-header">
          <span>标签管理</span>
          <el-button type="primary" @click="openAddDialog">添加标签</el-button>
        </div>
      </template>
      
      <el-table :data="tagsList" style="width: 100%">
        <el-table-column prop="id" label="ID" width="80" />
        <el-table-column prop="tagName" label="标签名称" />
        <el-table-column label="操作" width="150">
          <template #default="scope">
            <el-button type="primary" size="small" @click="openEditDialog(scope.row)">编辑</el-button>
            <el-button type="danger" size="small" @click="deleteTag(scope.row.id)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>
    
    <!-- 添加标签对话框 -->
    <el-dialog v-model="dialogVisible" :title="dialogTitle" width="500px">
      <el-form :model="tagForm" :rules="rules" ref="tagFormRef" label-width="80px">
        <el-form-item label="标签名称" prop="tagName">
          <el-input v-model="tagForm.tagName" placeholder="请输入标签名称"></el-input>
        </el-form-item>
      </el-form>
      <template #footer>
        <span class="dialog-footer">
          <el-button @click="dialogVisible = false">取消</el-button>
          <el-button type="primary" @click="saveTag">确定</el-button>
        </span>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import request from '../api/request'
import { ElMessage } from 'element-plus'

const tagsList = ref([])
const dialogVisible = ref(false)
const dialogTitle = ref('添加标签')
const tagFormRef = ref(null)
const tagForm = reactive({
  id: '',
  tagName: ''
})

const rules = {
  tagName: [
    { required: true, message: '请输入标签名称', trigger: 'blur' }
  ]
}

const getTags = async () => {
  try {
    const response = await request.get('/client/book/tag/list/')
    
    if (response.code === 200) {
      tagsList.value = response.data.list
    }
  } catch (error) {
    console.error('获取标签列表失败:', error)
  }
}

const openAddDialog = () => {
  dialogTitle.value = '添加标签'
  tagForm.id = ''
  tagForm.tagName = ''
  dialogVisible.value = true
}

const openEditDialog = (row) => {
  dialogTitle.value = '编辑标签'
  tagForm.id = row.id
  tagForm.tagName = row.tagName
  dialogVisible.value = true
}

const saveTag = async () => {
  if (!tagFormRef.value) return
  
  await tagFormRef.value.validate(async (valid) => {
    if (valid) {
      try {
        let response
        if (tagForm.id) {
          // 编辑标签
          response = await request.put(`/client/book/tag/edit/${tagForm.id}/`, {
            tagName: tagForm.tagName
          })
        } else {
          // 添加标签
          response = await request.post('/client/book/tag/create/', {
            tagName: tagForm.tagName
          })
        }
        
        if (response.code === 200) {
          dialogVisible.value = false
          getTags()
          ElMessage.success(tagForm.id ? '编辑成功' : '添加成功')
        } else {
          ElMessage.error(response.msg || '操作失败')
        }
      } catch (error) {
        console.error('保存标签失败:', error)
        ElMessage.error('保存失败，请检查网络连接')
      }
    }
  })
}

const deleteTag = async (id) => {
  try {
    const response = await request.delete(`/client/book/tag/delete/${id}/`)
    if (response.code === 200) {
      getTags()
      ElMessage.success('删除成功')
    } else {
      ElMessage.error(response.msg || '删除失败')
    }
  } catch (error) {
    console.error('删除标签失败:', error)
    ElMessage.error('删除失败，请检查网络连接')
  }
}

onMounted(() => {
  getTags()
})
</script>

<style scoped>
.tags {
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

.el-table {
  width: 100%;
}

.el-table__body-wrapper {
  max-height: calc(100vh - 240px);
  overflow-y: auto;
}
</style>