<template>
  <div class="books">
    <el-card shadow="hover">
      <template #header>
        <div class="card-header">
          <span>图书管理</span>
          <el-button type="primary" @click="openAddDialog">新增图书</el-button>
        </div>
      </template>
      
      <el-table :data="booksList" style="width: 100%">
        <el-table-column prop="id" label="ID" width="80" />
        <el-table-column prop="title" label="书名" />
        <el-table-column prop="sellerNickname" label="卖家" width="120" />
        <el-table-column prop="originalPrice" label="原价" width="100" />
        <el-table-column prop="sellPrice" label="售价" width="100" />
        <el-table-column prop="viewCount" label="浏览量" width="100" />
        <el-table-column prop="status" label="状态" width="100">
          <template #default="scope">
            <el-tag v-if="scope.row.status === 0" type="info">在售</el-tag>
            <el-tag v-else type="danger">已售出</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="createTime" label="创建时间" width="180" />
        <el-table-column label="操作" width="180">
          <template #default="scope">
            <el-button type="primary" size="small" @click="openEditDialog(scope.row)">编辑</el-button>
            <el-button type="danger" size="small" @click="deleteBook(scope.row.id)">删除</el-button>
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
    
    <!-- 新增/编辑图书对话框 -->
    <el-dialog v-model="dialogVisible" :title="dialogTitle" width="600px">
      <el-form :model="bookForm" :rules="rules" ref="bookFormRef" label-width="100px">
        <el-form-item label="书名" prop="title">
          <el-input v-model="bookForm.title" placeholder="请输入书名"></el-input>
        </el-form-item>
        <el-form-item label="ISBN" prop="isbn">
          <el-input v-model="bookForm.isbn" placeholder="请输入ISBN"></el-input>
        </el-form-item>
        <el-form-item label="原价" prop="originalPrice">
          <el-input v-model.number="bookForm.originalPrice" type="number" placeholder="请输入原价"></el-input>
        </el-form-item>
        <el-form-item label="售价" prop="sellPrice">
          <el-input v-model.number="bookForm.sellPrice" type="number" placeholder="请输入售价"></el-input>
        </el-form-item>
        <el-form-item label="取货方式" prop="takeType">
          <el-select v-model="bookForm.takeType" placeholder="请选择取货方式">
            <el-option label="线上" value="1"></el-option>
            <el-option label="线下" value="0"></el-option>
          </el-select>
        </el-form-item>
        <el-form-item label="标签" prop="tags">
          <el-select v-model="bookForm.tags" multiple placeholder="请选择标签（最多3个）" :multiple-limit="3">
            <el-option v-for="tag in tags" :key="tag.id" :label="tag.tagName" :value="tag.id"></el-option>
          </el-select>
        </el-form-item>
        <el-form-item label="状态">
          <el-switch v-model="bookForm.status" active-value="0" inactive-value="1" active-text="在售" inactive-text="已售出"></el-switch>
        </el-form-item>
        <el-form-item label="描述" prop="description">
          <el-input v-model="bookForm.description" type="textarea" rows="4" placeholder="请输入图书描述"></el-input>
        </el-form-item>
        <el-form-item label="图片">
          <el-upload
            class="upload-demo"
            action="http://localhost:8001/api/common/upload/"
            :headers="{ Authorization: `Bearer ${token}` }"
            :on-success="handleImageUpload"
            :multiple="true"
            :limit="5"
            :on-exceed="handleExceed"
            list-type="picture-card"
            :file-list="fileList"
          >
            <el-icon><Plus /></el-icon>
            <template #file="{file}">
              <div>
                <img :src="file.url" class="upload-image" />
                <span class="el-upload-list__item-actions">
                  <span class="el-upload-list__item-preview" @click="handlePreview(file)">
                    <el-icon><ZoomIn /></el-icon>
                  </span>
                  <span class="el-upload-list__item-delete" @click="handleRemove(file)">
                    <el-icon><Delete /></el-icon>
                  </span>
                </span>
              </div>
            </template>
          </el-upload>
        </el-form-item>
      </el-form>
      <template #footer>
        <span class="dialog-footer">
          <el-button @click="dialogVisible = false">取消</el-button>
          <el-button type="primary" @click="saveBook">确定</el-button>
        </span>
      </template>
    </el-dialog>
    
    <!-- 图片预览对话框 -->
    <el-dialog title="图片预览" v-model="previewVisible">
      <img :src="previewImage" class="preview-image" />
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import request from '../api/request'
import { ElMessage } from 'element-plus'
import { Plus, ZoomIn, Delete } from '@element-plus/icons-vue'

const booksList = ref([])
const total = ref(0)
const currentPage = ref(1)
const pageSize = ref(10)
const categories = ref([])
const tags = ref([])
const token = ref('')

// 新增/编辑对话框相关
const dialogVisible = ref(false)
const dialogTitle = ref('新增图书')
const bookFormRef = ref(null)
const bookForm = ref({
  id: '',
  title: '',
  isbn: '',
  originalPrice: 0,
  sellPrice: 0,
  takeType: '',
  tags: [],
  status: 0,
  description: '',
  images: []
})

const fileList = ref([])
const imageUrls = ref([])
const previewVisible = ref(false)
const previewImage = ref('')

const rules = {
  title: [
    { required: true, message: '请输入书名', trigger: 'blur' }
  ],
  author: [
    { required: true, message: '请输入作者', trigger: 'blur' }
  ],
  originalPrice: [
    { required: true, message: '请输入原价', trigger: 'blur' },
    { type: 'number', message: '请输入有效价格', trigger: 'blur' }
  ],
  sellPrice: [
    { required: true, message: '请输入售价', trigger: 'blur' },
    { type: 'number', message: '请输入有效价格', trigger: 'blur' }
  ],
  categoryId: [
    { required: true, message: '请选择分类', trigger: 'blur' }
  ],
  tags: [
    { required: true, message: '请选择标签', trigger: 'blur' }
  ]
}

const getBooks = async () => {
  try {
    const response = await request.get('/admin/book/list/', {
      params: {
        page: currentPage.value,
        size: pageSize.value
      }
    })
    
    if (response.code === 200) {
      booksList.value = response.data.list
      total.value = response.data.total
    }
  } catch (error) {
    console.error('获取图书列表失败:', error)
  }
}

const getCategories = async () => {
  try {
    const response = await request.get('/common/category/list/')
    if (response.code === 200) {
      categories.value = response.data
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
    }
  } catch (error) {
    console.error('获取标签列表失败:', error)
  }
}

const handleSizeChange = (size) => {
  pageSize.value = size
  getBooks()
}

const handleCurrentChange = (current) => {
  currentPage.value = current
  getBooks()
}

const openAddDialog = () => {
  dialogTitle.value = '新增图书'
  bookForm.value = {
    id: '',
    title: '',
    isbn: '',
    originalPrice: 0,
    sellPrice: 0,
    takeType: '',
    tags: [],
    status: 0,
    description: '',
    images: []
  }
  fileList.value = []
  imageUrls.value = []
  dialogVisible.value = true
}

const openEditDialog = (row) => {
  dialogTitle.value = '编辑图书'
  bookForm.value = {
    id: row.id,
    title: row.title,
    isbn: row.isbn || '',
    originalPrice: row.originalPrice,
    sellPrice: row.sellPrice,
    takeType: row.takeType || '',
    tags: row.tags ? row.tags.map(tag => tag.id) : [],
    status: row.status,
    description: row.description || '',
    images: row.images || []
  }
  // 初始化图片列表
  fileList.value = []
  imageUrls.value = []
  if (row.images) {
    row.images.forEach(image => {
      fileList.value.push({
        url: `http://localhost:8001${image}`
      })
      imageUrls.value.push(image)
    })
  }
  dialogVisible.value = true
}

const handleExceed = (files, fileList) => {
  ElMessage.warning('最多只能上传5张图片')
}

const handlePreview = (file) => {
  previewImage.value = file.url
  previewVisible.value = true
}

const handleRemove = (file) => {
  const index = imageUrls.value.indexOf(file.url.replace('http://localhost:8001', ''))
  if (index > -1) {
    imageUrls.value.splice(index, 1)
  }
  const fileIndex = fileList.value.findIndex(item => item.url === file.url)
  if (fileIndex > -1) {
    fileList.value.splice(fileIndex, 1)
  }
}

const handleImageUpload = (response, file, fileList) => {
  if (response.code === 200) {
    imageUrls.value.push(response.data.imageUrl)
    ElMessage.success('图片上传成功')
  } else {
    ElMessage.error('图片上传失败')
  }
}

const saveBook = async () => {
  if (!bookFormRef.value) return
  
  await bookFormRef.value.validate(async (valid) => {
    if (valid) {
      try {
        const bookData = {
          title: bookForm.value.title,
          isbn: bookForm.value.isbn,
          originalPrice: bookForm.value.originalPrice,
          sellPrice: bookForm.value.sellPrice,
          description: bookForm.value.description,
          takeType: bookForm.value.takeType,
          tagIds: bookForm.value.tags,
          imageUrls: imageUrls.value
        }
        
        let response
        if (bookForm.value.id) {
          // 编辑图书
          response = await request.put(`/client/book/edit/${bookForm.value.id}/`, bookData)
        } else {
          // 新增图书
          response = await request.post('/client/book/publish/', bookData)
        }
        
        if (response.code === 200) {
          dialogVisible.value = false
          getBooks()
          ElMessage.success(bookForm.value.id ? '编辑成功' : '新增成功')
        } else {
          ElMessage.error(response.msg || '操作失败')
        }
      } catch (error) {
        console.error('保存图书失败:', error)
        ElMessage.error('保存失败，请检查网络连接')
      }
    }
  })
}

const deleteBook = async (id) => {
  try {
    const response = await request.delete(`/client/book/delete/${id}/`)
    if (response.code === 200) {
      getBooks()
      ElMessage.success('删除成功')
    } else {
      ElMessage.error(response.msg || '操作失败')
    }
  } catch (error) {
    console.error('删除图书失败:', error)
    ElMessage.error('删除失败，请检查网络连接')
  }
}

const getToken = () => {
  // 从localStorage获取token
  token.value = localStorage.getItem('token') || ''
}

onMounted(() => {
  getToken()
  getBooks()
  getCategories()
  getTags()
})
</script>

<style scoped>
.books {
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

.upload-image {
  width: 100%;
  height: 100px;
  object-fit: cover;
}

.preview-image {
  width: 100%;
  max-height: 500px;
  object-fit: contain;
}
</style>