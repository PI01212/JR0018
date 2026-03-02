<template>
  <div class="categories">
    <el-card shadow="hover">
      <template #header>
        <div class="card-header">
          <span>分类管理</span>
          <el-button type="primary" @click="openAddDialog">添加分类</el-button>
        </div>
      </template>
      
      <el-table :data="categoriesList" style="width: 100%">
        <el-table-column prop="id" label="ID" width="80" />
        <el-table-column prop="name" label="分类名称" />
        <el-table-column label="状态" width="100">
          <template #default="scope">
            <el-tag :type="scope.row.status ? 'success' : 'danger'">
              {{ scope.row.status ? '上架' : '下架' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="150">
          <template #default="scope">
            <el-button type="primary" size="small" @click="openEditDialog(scope.row)">编辑</el-button>
            <el-button type="danger" size="small" @click="deleteCategory(scope.row.id)">删除</el-button>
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
    
    <!-- 添加分类对话框 -->
    <el-dialog v-model="dialogVisible" :title="dialogTitle" width="500px">
      <el-form :model="categoryForm" :rules="rules" ref="categoryFormRef" label-width="80px">
        <el-form-item label="分类名称" prop="name">
          <el-input v-model="categoryForm.name" placeholder="请输入分类名称"></el-input>
        </el-form-item>

        <el-form-item label="排序" prop="order">
          <el-input-number v-model="categoryForm.order" :min="0" placeholder="请输入排序号"></el-input-number>
        </el-form-item>
        <el-form-item label="分类图片">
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
        <el-form-item label="绑定标签">
          <el-select
            v-model="categoryForm.tags"
            multiple
            filterable
            allow-create
            default-first-option
            placeholder="请输入标签关键词"
            :filter-method="filterTags"
            :max-tag-count="5"
          >
            <el-option v-for="tag in filteredTags" :key="tag.id" :label="tag.tagName" :value="tag.id"></el-option>
          </el-select>
          <div class="tag-hint">最多选择5个标签</div>
        </el-form-item>
        <el-form-item label="状态">
          <el-switch v-model="categoryForm.status" active-text="上架" inactive-text="下架"></el-switch>
        </el-form-item>
      </el-form>
      <template #footer>
        <span class="dialog-footer">
          <el-button @click="dialogVisible = false">取消</el-button>
          <el-button type="primary" @click="saveCategory">确定</el-button>
        </span>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import request from '../api/request'
import { ElMessage } from 'element-plus'
import { Plus } from '@element-plus/icons-vue'

const categoriesList = ref([])
const total = ref(0)
const currentPage = ref(1)
const pageSize = ref(10)
const dialogVisible = ref(false)
const dialogTitle = ref('添加分类')
const categoryFormRef = ref(null)
const categoryForm = reactive({
  id: '',
  name: '',
  order: 0,
  tags: [],
  status: true // 默认上架
})

const fileList = ref([])
const imageUrl = ref('')
const tags = ref([])
const filteredTags = ref([])

const rules = {
  name: [
    { required: true, message: '请输入分类名称', trigger: 'blur' }
  ]
}

const getCategories = async () => {
  try {
    const response = await request.get('/common/category/list/')
    
    if (response.code === 200) {
      categoriesList.value = response.data
      total.value = response.data.length
    }
  } catch (error) {
    console.error('获取分类列表失败:', error)
  }
}

const getTags = async () => {
  try {
    const response = await request.get('/common/tags/')
    if (response.code === 200) {
      tags.value = response.data
      filteredTags.value = [...response.data]
    }
  } catch (error) {
    console.error('获取标签列表失败:', error)
  }
}

const filterTags = (query) => {
  if (query) {
    filteredTags.value = tags.value.filter(tag => 
      tag.tagName.toLowerCase().includes(query.toLowerCase())
    )
  } else {
    filteredTags.value = [...tags.value]
  }
}

const openAddDialog = () => {
  dialogTitle.value = '添加分类'
  categoryForm.id = ''
  categoryForm.name = ''
  categoryForm.icon = ''
  categoryForm.order = 0
  categoryForm.tags = []
  categoryForm.status = true // 默认上架
  fileList.value = []
  imageUrl.value = ''
  dialogVisible.value = true
}

const openEditDialog = (row) => {
  dialogTitle.value = '编辑分类'
  categoryForm.id = row.id
  categoryForm.name = row.name
  categoryForm.order = row.order || 0
  categoryForm.tags = row.tags || []
  categoryForm.status = row.status !== undefined ? row.status : true // 默认为上架
  // 初始化图片列表
  fileList.value = []
  imageUrl.value = ''
  if (row.image) {
    fileList.value.push({
      url: `http://localhost:8001/media/${row.image}`
    })
    imageUrl.value = row.image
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
    imageUrl.value = response.data.imageUrl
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
    if (categoryFormRef.value) {
      categoryFormRef.value.validateField('icon')
    }
  } else {
    ElMessage.error('图片上传失败')
  }
}

const saveCategory = async () => {
  if (!categoryFormRef.value) return
  
  await categoryFormRef.value.validate(async (valid) => {
    if (valid) {
      try {
        const categoryData = {
          name: categoryForm.name,
          order: categoryForm.order || 0,
          tags: categoryForm.tags,
          image: imageUrl.value,
          status: categoryForm.status
        }
        
        let response
        if (categoryForm.id) {
          // 编辑分类
          response = await request.put(`/admin/category/edit/${categoryForm.id}/`, categoryData)
        } else {
          // 添加分类
          response = await request.post('/admin/category/add/', categoryData)
        }
        
        if (response.code === 200) {
          dialogVisible.value = false
          getCategories()
          ElMessage.success(categoryForm.id ? '编辑成功' : '添加成功')
        } else {
          ElMessage.error(response.msg || '操作失败')
        }
      } catch (error) {
        console.error('保存分类失败:', error)
        ElMessage.error('保存失败，请检查网络连接')
      }
    }
  })
}

const deleteCategory = async (id) => {
  try {
    const response = await request.delete(`/admin/category/delete/${id}/`)
    if (response.code === 200) {
      getCategories()
      ElMessage.success('删除成功')
    } else {
      ElMessage.error(response.msg || '删除失败')
    }
  } catch (error) {
    console.error('删除分类失败:', error)
    ElMessage.error('删除失败，请检查网络连接')
  }
}

const handleSizeChange = (size) => {
  // 分类列表不需要分页
}

const handleCurrentChange = (current) => {
  // 分类列表不需要分页
}

onMounted(() => {
  getCategories()
  getTags()
})
</script>

<style scoped>
.categories {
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

.dialog-footer {
  width: 100%;
  display: flex;
  justify-content: flex-end;
}

.tag-hint {
  font-size: 12px;
  color: #999;
  margin-top: 5px;
}
</style>