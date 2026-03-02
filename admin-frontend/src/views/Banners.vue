<template>
  <div class="banners">
    <el-card shadow="hover">
      <template #header>
        <div class="card-header">
          <span>轮播图管理</span>
          <el-button type="primary" @click="openAddDialog">添加轮播图</el-button>
        </div>
      </template>
      
      <el-table :data="bannersList" style="width: 100%">
        <el-table-column prop="id" label="ID" width="80" />
        <el-table-column label="图片" width="120">
          <template #default="scope">
            <el-image
              :src="`http://localhost:8001/media/${scope.row.imageUrl}`"
              fit="cover"
              style="width: 80px; height: 40px"
            />
          </template>
        </el-table-column>
        <el-table-column prop="title" label="标题" />
        <el-table-column prop="linkUrl" label="链接URL" />
        <el-table-column prop="order" label="排序" width="80" />
        <el-table-column prop="isActive" label="状态" width="100">
          <template #default="scope">
            <el-tag v-if="scope.row.isActive" type="success">激活</el-tag>
            <el-tag v-else type="danger">禁用</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="150">
          <template #default="scope">
            <el-button type="primary" size="small" @click="openEditDialog(scope.row)">编辑</el-button>
            <el-button type="danger" size="small" @click="deleteBanner(scope.row.id)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>
    
    <!-- 添加轮播图对话框 -->
    <el-dialog v-model="dialogVisible" :title="dialogTitle" width="600px">
      <el-form :model="bannerForm" :rules="rules" ref="bannerFormRef" label-width="100px">
        <el-form-item label="标题" prop="title">
          <el-input v-model="bannerForm.title" placeholder="请输入标题"></el-input>
        </el-form-item>
        <el-form-item label="图片" prop="imageUrl">
          <el-upload
            class="upload-demo"
            :http-request="handleHttpRequest"
            :on-success="handleImageUpload"
            :file-list="fileList"
            list-type="picture-card"
            :limit="1"
          >
            <el-icon><Plus /></el-icon>
          </el-upload>
        </el-form-item>
        <el-form-item label="链接URL" prop="linkUrl">
          <el-input v-model="bannerForm.linkUrl" placeholder="请输入链接URL"></el-input>
        </el-form-item>
        <el-form-item label="排序" prop="order">
          <el-input-number v-model="bannerForm.order" :min="0" placeholder="请输入排序号"></el-input-number>
        </el-form-item>
        <el-form-item label="状态">
          <el-switch v-model="bannerForm.isActive" active-text="激活" inactive-text="禁用"></el-switch>
        </el-form-item>
      </el-form>
      <template #footer>
        <span class="dialog-footer">
          <el-button @click="dialogVisible = false">取消</el-button>
          <el-button type="primary" @click="saveBanner">确定</el-button>
        </span>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import request from '../api/request'
import { ElMessage } from 'element-plus'
import { Plus, Picture } from '@element-plus/icons-vue'

const bannersList = ref([])
const dialogVisible = ref(false)
const dialogTitle = ref('添加轮播图')
const bannerFormRef = ref(null)
const bannerForm = reactive({
  id: '',
  title: '',
  imageUrl: '',
  linkUrl: '',
  order: 0,
  isActive: true
})

const fileList = ref([])

const rules = {
  title: [
    { required: true, message: '请输入标题', trigger: 'blur' }
  ],
  imageUrl: [
    { required: true, message: '请上传图片', trigger: 'blur' }
  ]
}

const getBanners = async () => {
  try {
    const response = await request.get('/common/carousel/all/')
    
    if (response.code === 200) {
      bannersList.value = response.data
    }
  } catch (error) {
    console.error('获取轮播图列表失败:', error)
  }
}

const openAddDialog = () => {
  dialogTitle.value = '添加轮播图'
  bannerForm.id = ''
  bannerForm.title = ''
  bannerForm.imageUrl = ''
  bannerForm.linkUrl = ''
  bannerForm.order = 0
  bannerForm.isActive = true
  fileList.value = []
  dialogVisible.value = true
}

const openEditDialog = (row) => {
  dialogTitle.value = '编辑轮播图'
  bannerForm.id = row.id
  bannerForm.title = row.title
  bannerForm.imageUrl = row.imageUrl
  bannerForm.linkUrl = row.linkUrl
  bannerForm.order = row.order
  bannerForm.isActive = row.isActive
  // 初始化图片列表
  fileList.value = []
  if (row.imageUrl) {
    fileList.value.push({
      url: `http://localhost:8001/media/${row.imageUrl}`
    })
  }
  dialogVisible.value = true
}

const handleHttpRequest = async (options) => {
  try {
    const formData = new FormData()
    formData.append('file', options.file)
    
    const response = await request.post('/common/upload/', formData, {
      headers: {
        'Content-Type': 'multipart/form-data'
      }
    })
    
    options.onSuccess(response, options.file, [])
  } catch (error) {
    options.onError(error)
  }
}

const handleImageUpload = (response, file, fileList) => {
  if (response && response.code === 200) {
    bannerForm.imageUrl = response.data.imageUrl
    // 更新 fileList 中的 URL 为完整的 URL
    if (file && fileList) {
      fileList.forEach(item => {
        if (item.uid === file.uid) {
          item.url = `http://localhost:8001/media/${response.data.imageUrl}`
        }
      })
    }
    ElMessage.success('图片上传成功')
    // 手动触发表单验证
    if (bannerFormRef.value) {
      bannerFormRef.value.validateField('imageUrl')
    }
  } else {
    ElMessage.error('图片上传失败')
  }
}

const saveBanner = async () => {
  if (!bannerFormRef.value) return
  
  await bannerFormRef.value.validate(async (valid) => {
    if (valid) {
      try {
        let response
        if (bannerForm.id) {
          // 编辑轮播图
          response = await request.put(`/common/carousel/edit/${bannerForm.id}/`, {
            title: bannerForm.title,
            imageUrl: bannerForm.imageUrl,
            linkUrl: bannerForm.linkUrl,
            order: bannerForm.order,
            isActive: bannerForm.isActive
          })
        } else {
          // 添加轮播图
          response = await request.post('/common/carousel/add/', {
            title: bannerForm.title,
            imageUrl: bannerForm.imageUrl,
            linkUrl: bannerForm.linkUrl,
            order: bannerForm.order,
            isActive: bannerForm.isActive
          })
        }
        
        if (response.code === 200) {
          dialogVisible.value = false
          getBanners()
          ElMessage.success(bannerForm.id ? '编辑成功' : '添加成功')
        } else {
          ElMessage.error(response.msg || '操作失败')
        }
      } catch (error) {
        console.error('保存轮播图失败:', error)
        ElMessage.error('保存失败，请检查网络连接')
      }
    }
  })
}

const deleteBanner = async (id) => {
  try {
    const response = await request.delete(`/common/carousel/delete/${id}/`)
    if (response.code === 200) {
      getBanners()
      ElMessage.success('删除成功')
    } else {
      ElMessage.error(response.msg || '删除失败')
    }
  } catch (error) {
    console.error('删除轮播图失败:', error)
    ElMessage.error('删除失败，请检查网络连接')
  }
}

onMounted(() => {
  getBanners()
})
</script>

<style scoped>
.banners {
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