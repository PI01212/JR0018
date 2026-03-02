# 校园二手书平台推荐系统实现方案（CB + CF）

## 目录
1. [整体架构](#整体架构)
2. [依赖库](#依赖库)
3. [数据库表设计](#数据库表设计)
4. [后端代码结构](#后端代码结构)
5. [核心逻辑实现](#核心逻辑实现)
6. [定时任务](#定时任务)
7. [API 接口](#api-接口)
8. [前端接入](#前端接入)
9. [完整数据流](#完整数据流)

---

## 整体架构

```
用户行为埋点（浏览/收藏/购买）
        ↓
   tb_user_behavior（行为表）
        ↓
   定时任务（每小时）
   ├── CB 计算：书籍内容相似度矩阵
   └── CF 计算：用户相似度 + 推荐书单
        ↓
   tb_recommendation（推荐结果缓存表）
        ↓
   API 接口直接查表返回
```

两种推荐逻辑：

- **CB（基于内容）**：分析书籍本身的标题、描述、标签，推荐内容相似的书籍，用于书籍详情页的「你可能还喜欢」模块
- **CF（协同过滤）**：分析用户行为，找到与你行为相似的用户，把他们看过但你没看过的书推荐给你，用于首页的「为你推荐」模块

---

## 依赖库

在 `booktrade-backend/requirements.txt` 中新增：

```
scikit-learn==1.4.0
pandas==2.2.0
numpy==1.26.0
scipy==1.12.0
django-apscheduler==0.6.2
```

安装：

```bash
pip install scikit-learn pandas numpy scipy django-apscheduler
```

---

## 数据库表设计

### 新增表1：用户行为表 `tb_user_behavior`

记录用户与书籍的交互，是 CF 的数据来源。

```python
# book/models.py 中新增

class UserBehavior(models.Model):
    BEHAVIOR_TYPES = (
        (1, '浏览'),
        (2, '收藏'),
        (3, '购买'),
    )
    user = models.ForeignKey(
        'user.User', on_delete=models.CASCADE, related_name='behaviors', verbose_name='用户'
    )
    book = models.ForeignKey(
        'book.Book', on_delete=models.CASCADE, related_name='behaviors', verbose_name='书籍'
    )
    behavior_type = models.IntegerField(choices=BEHAVIOR_TYPES, verbose_name='行为类型')
    score = models.FloatField(default=1.0, verbose_name='权重分')
    create_time = models.DateTimeField(auto_now_add=True, verbose_name='创建时间')
    update_time = models.DateTimeField(auto_now=True, verbose_name='更新时间')

    class Meta:
        db_table = 'tb_user_behavior'
        unique_together = ('user', 'book', 'behavior_type')
        verbose_name = '用户行为'
```

**行为权重说明：**

| 行为类型 | behavior_type 值 | 权重分 | 原因 |
|----------|-----------------|--------|------|
| 浏览 | 1 | 1.0 | 兴趣最弱，可能只是随意点开 |
| 收藏 | 2 | 3.0 | 有明确意向 |
| 购买 | 3 | 5.0 | 最强信号 |

---

### 新增表2：推荐结果缓存表 `tb_recommendation`

存储定时任务预计算好的推荐结果，接口查询时直接读取，避免实时计算耗时。

```python
# book/models.py 中新增

class Recommendation(models.Model):
    REC_TYPES = (
        ('cb', '内容推荐'),
        ('cf', '协同过滤'),
        ('hot', '热门兜底'),
    )
    # CB 推荐：source_id 是书籍ID；CF 推荐：source_id 是用户ID
    source_id = models.IntegerField(verbose_name='来源ID（书籍ID或用户ID）')
    rec_type = models.CharField(max_length=10, choices=REC_TYPES, verbose_name='推荐类型')
    book_ids = models.JSONField(default=list, verbose_name='推荐书籍ID列表')
    update_time = models.DateTimeField(auto_now=True, verbose_name='更新时间')

    class Meta:
        db_table = 'tb_recommendation'
        unique_together = ('source_id', 'rec_type')
        verbose_name = '推荐结果'
```

执行迁移：

```bash
python manage.py makemigrations
python manage.py migrate
```

---

## 后端代码结构

```
booktrade-backend/
└── book/
    ├── models.py          # 新增 UserBehavior、Recommendation 模型
    ├── recommender.py     # 新增：CB 和 CF 核心计算逻辑
    ├── tasks.py           # 新增：定时任务
    ├── views.py           # 新增：推荐相关接口
    └── urls.py            # 新增：路由注册
```

---

## 核心逻辑实现

新建文件 `book/recommender.py`，包含 CB 和 CF 两个类。

### CB 内容推荐器

**原理**：将书籍的文字信息（书名 + 描述 + 标签）向量化，用余弦相似度衡量书与书的相似程度。

```python
# book/recommender.py

import pandas as pd
import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity
from scipy.sparse import csr_matrix


class ContentBasedRecommender:
    """基于书籍内容的推荐（CB）"""

    def compute_all(self, top_n=10):
        """
        预计算所有书籍的相似推荐，返回格式：
        { book_id: [similar_book_id1, similar_book_id2, ...] }
        """
        from .models import Book

        # 1. 取出所有上架书籍及其标签
        books = list(
            Book.objects.filter(status=0)
            .prefetch_related('tags')
            .values('id', 'title', 'description')
        )
        if len(books) < 2:
            return {}

        book_tags = {}
        for book in Book.objects.filter(status=0).prefetch_related('tags'):
            book_tags[book.id] = ' '.join([t.tag_name for t in book.tags.all()])

        df = pd.DataFrame(books)
        df['tag_text'] = df['id'].map(book_tags).fillna('')

        # 2. 拼接特征文本：书名 × 3（增加权重）+ 描述 + 标签 × 2
        df['content'] = (
            (df['title'].fillna('') + ' ') * 3 +
            df['description'].fillna('') + ' ' +
            (df['tag_text'] + ' ') * 2
        )

        # 3. TF-IDF 向量化（字符级 2-gram，适合中文，无需分词）
        tfidf = TfidfVectorizer(analyzer='char', ngram_range=(1, 2), max_features=5000)
        tfidf_matrix = tfidf.fit_transform(df['content'])

        # 4. 计算所有书籍两两之间的余弦相似度（N×N 矩阵）
        sim_matrix = cosine_similarity(tfidf_matrix)

        # 5. 为每本书提取 top_n 相似书（排除自身）
        result = {}
        book_ids = df['id'].tolist()
        for idx, book_id in enumerate(book_ids):
            sim_scores = list(enumerate(sim_matrix[idx]))
            sim_scores = sorted(sim_scores, key=lambda x: x[1], reverse=True)
            similar_ids = [
                int(book_ids[i])
                for i, score in sim_scores
                if book_ids[i] != book_id and score > 0.01
            ][:top_n]
            result[int(book_id)] = similar_ids

        return result


class CollaborativeFilteringRecommender:
    """基于用户行为的协同过滤推荐（CF，User-Based）"""

    def compute_all(self, top_n=10):
        """
        预计算所有用户的个性化推荐，返回格式：
        { user_id: [book_id1, book_id2, ...] }
        """
        from .models import UserBehavior

        # 1. 读取所有行为数据
        behaviors = list(UserBehavior.objects.values('user_id', 'book_id', 'score'))
        if not behaviors:
            return {}

        df = pd.DataFrame(behaviors)
        # 同一用户对同一本书取最高分（比如既浏览又购买，取购买分5.0）
        df = df.groupby(['user_id', 'book_id'])['score'].max().reset_index()

        # 2. 构建用户×书籍矩阵（行=用户，列=书籍，值=权重分）
        user_item_matrix = df.pivot(
            index='user_id', columns='book_id', values='score'
        ).fillna(0)

        # 3. 计算用户间余弦相似度
        matrix = csr_matrix(user_item_matrix.values)
        sim_matrix = cosine_similarity(matrix)
        user_ids = user_item_matrix.index.tolist()

        result = {}
        for user_idx, user_id in enumerate(user_ids):
            # 4. 找相似用户（Top 20，排除自身）
            sim_scores = list(enumerate(sim_matrix[user_idx]))
            sim_scores = sorted(sim_scores, key=lambda x: x[1], reverse=True)
            similar_user_indices = [
                i for i, score in sim_scores[1:21] if score > 0
            ]

            if not similar_user_indices:
                result[int(user_id)] = []
                continue

            # 5. 当前用户已交互的书
            user_books = set(df[df['user_id'] == user_id]['book_id'].tolist())

            # 6. 汇总相似用户交互过但当前用户没看过的书，按累计分排序
            candidate_scores = {}
            for sim_idx in similar_user_indices:
                sim_user_id = user_ids[sim_idx]
                sim_weight = sim_matrix[user_idx][sim_idx]  # 相似度作为权重
                sim_user_books = df[df['user_id'] == sim_user_id]
                for _, row in sim_user_books.iterrows():
                    if row['book_id'] not in user_books:
                        candidate_scores[row['book_id']] = (
                            candidate_scores.get(row['book_id'], 0)
                            + row['score'] * sim_weight
                        )

            sorted_books = sorted(
                candidate_scores.items(), key=lambda x: x[1], reverse=True
            )
            result[int(user_id)] = [int(bid) for bid, _ in sorted_books[:top_n]]

        return result

    def get_hot_books(self, top_n=10):
        """冷启动兜底：返回浏览量最高的热门书籍"""
        from .models import Book
        books = Book.objects.filter(status=0).order_by('-view_count')[:top_n]
        return [b.id for b in books]
```

---

## 定时任务

新建文件 `book/tasks.py`，每小时重新计算一次推荐结果并写入缓存表。

```python
# book/tasks.py

import logging
from .recommender import ContentBasedRecommender, CollaborativeFilteringRecommender
from .models import Recommendation

logger = logging.getLogger(__name__)


def run_cb_task():
    """定时执行 CB 推荐计算"""
    logger.info('[CB Task] 开始计算内容推荐...')
    rec = ContentBasedRecommender()
    all_results = rec.compute_all(top_n=10)

    for book_id, similar_ids in all_results.items():
        Recommendation.objects.update_or_create(
            source_id=book_id,
            rec_type='cb',
            defaults={'book_ids': similar_ids}
        )
    logger.info(f'[CB Task] 完成，共更新 {len(all_results)} 条记录')


def run_cf_task():
    """定时执行 CF 推荐计算"""
    logger.info('[CF Task] 开始计算协同过滤推荐...')
    rec = CollaborativeFilteringRecommender()
    all_results = rec.compute_all(top_n=10)

    for user_id, book_ids in all_results.items():
        Recommendation.objects.update_or_create(
            source_id=user_id,
            rec_type='cf',
            defaults={'book_ids': book_ids}
        )

    # 同时更新热门兜底
    hot_ids = rec.get_hot_books(top_n=10)
    Recommendation.objects.update_or_create(
        source_id=0,  # source_id=0 代表全站热门
        rec_type='hot',
        defaults={'book_ids': hot_ids}
    )
    logger.info(f'[CF Task] 完成，共更新 {len(all_results)} 个用户的推荐')
```

在 `booktrade/settings.py` 中注册定时任务：

```python
# settings.py

INSTALLED_APPS = [
    ...
    'django_apscheduler',
]

# 定时任务配置
APSCHEDULER_DATETIME_FORMAT = 'N j, Y, f:s a'
APSCHEDULER_RUN_NOW_TIMEOUT = 25
```

新建文件 `booktrade/scheduler.py`：

```python
# booktrade/scheduler.py

from apscheduler.schedulers.background import BackgroundScheduler
from django_apscheduler.jobstores import DjangoJobStore
from book.tasks import run_cb_task, run_cf_task


def start():
    scheduler = BackgroundScheduler()
    scheduler.add_jobstore(DjangoJobStore(), 'default')

    # 每小时执行一次 CB 计算
    scheduler.add_job(
        run_cb_task,
        trigger='interval',
        hours=1,
        id='cb_recommendation',
        replace_existing=True
    )

    # 每小时执行一次 CF 计算
    scheduler.add_job(
        run_cf_task,
        trigger='interval',
        hours=1,
        id='cf_recommendation',
        replace_existing=True
    )

    scheduler.start()
```

在 `booktrade/apps.py` 中启动调度器（Django 启动时自动运行）：

```python
# booktrade/apps.py

from django.apps import AppConfig


class BooktradeConfig(AppConfig):
    name = 'booktrade'

    def ready(self):
        from booktrade.scheduler import start
        start()
```

---

## API 接口

在 `book/views.py` 中新增三个接口：

```python
# book/views.py（新增部分）

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.permissions import IsAuthenticated, AllowAny
from .models import UserBehavior, Recommendation, Book
from .serializers import BookListSerializer  # 使用现有序列化器


# 行为权重映射
BEHAVIOR_SCORE_MAP = {1: 1.0, 2: 3.0, 3: 5.0}


class RecordBehaviorView(APIView):
    """记录用户行为（CB/CF 数据来源）"""
    permission_classes = [IsAuthenticated]

    def post(self, request):
        book_id = request.data.get('bookId')
        behavior_type = request.data.get('behaviorType')  # 1/2/3

        if not book_id or behavior_type not in BEHAVIOR_SCORE_MAP:
            return Response({'code': 400, 'msg': '参数错误'})

        score = BEHAVIOR_SCORE_MAP[behavior_type]
        # 同类型行为只保留一条，重复触发不影响数据
        UserBehavior.objects.update_or_create(
            user=request.user,
            book_id=book_id,
            behavior_type=behavior_type,
            defaults={'score': score}
        )
        return Response({'code': 200, 'msg': '记录成功'})


class SimilarBooksView(APIView):
    """CB 推荐：书籍详情页「你可能还喜欢」"""
    permission_classes = [AllowAny]

    def get(self, request, book_id):
        try:
            rec = Recommendation.objects.get(source_id=book_id, rec_type='cb')
            book_ids = rec.book_ids
        except Recommendation.DoesNotExist:
            # 推荐结果还没生成，临时返回同分类书籍
            book = Book.objects.filter(id=book_id).first()
            if book:
                book_ids = list(
                    Book.objects.filter(category=book.category, status=0)
                    .exclude(id=book_id)
                    .values_list('id', flat=True)[:10]
                )
            else:
                book_ids = []

        books = Book.objects.filter(id__in=book_ids, status=0)
        # 按推荐顺序排序
        books = sorted(books, key=lambda b: book_ids.index(b.id) if b.id in book_ids else 999)
        serializer = BookListSerializer(books, many=True)
        return Response({'code': 200, 'msg': '成功', 'data': serializer.data})


class PersonalRecommendView(APIView):
    """CF 推荐：首页「为你推荐」"""
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user_id = request.user.id

        # 先查个性化推荐
        try:
            rec = Recommendation.objects.get(source_id=user_id, rec_type='cf')
            book_ids = rec.book_ids
        except Recommendation.DoesNotExist:
            book_ids = []

        # 个性化推荐不足10条，用热门兜底补齐
        if len(book_ids) < 10:
            try:
                hot_rec = Recommendation.objects.get(source_id=0, rec_type='hot')
                hot_ids = [bid for bid in hot_rec.book_ids if bid not in book_ids]
                book_ids = book_ids + hot_ids[:10 - len(book_ids)]
            except Recommendation.DoesNotExist:
                pass

        books = Book.objects.filter(id__in=book_ids, status=0)
        books = sorted(books, key=lambda b: book_ids.index(b.id) if b.id in book_ids else 999)
        serializer = BookListSerializer(books, many=True)
        return Response({'code': 200, 'msg': '成功', 'data': serializer.data})
```

在 `book/urls.py` 中注册路由：

```python
# book/urls.py（新增）

from django.urls import path
from . import views

urlpatterns = [
    ...
    # 记录用户行为
    path('behavior/record/', views.RecordBehaviorView.as_view()),
    # CB：相似书籍推荐
    path('similar/<int:book_id>/', views.SimilarBooksView.as_view()),
    # CF：个性化推荐
    path('recommend/personal/', views.PersonalRecommendView.as_view()),
]
```

---

## 接口文档

### 1. 记录用户行为

- **路径**：`/api/client/book/behavior/record/`
- **方法**：`POST`
- **权限**：需登录
- **请求参数**：

| 参数名 | 类型 | 必填 | 描述 |
|--------|------|------|------|
| bookId | number | 是 | 书籍ID |
| behaviorType | number | 是 | 1=浏览 2=收藏 3=购买 |

- **响应**：

```json
{ "code": 200, "msg": "记录成功" }
```

---

### 2. 相似书籍推荐（CB）

- **路径**：`/api/client/book/similar/<book_id>/`
- **方法**：`GET`
- **权限**：不需要登录
- **响应**：

```json
{
  "code": 200,
  "msg": "成功",
  "data": [
    {
      "id": 5,
      "title": "Python深度学习",
      "sellPrice": 30.0,
      "images": ["/media/books/5.png"],
      "tags": ["Python", "深度学习"]
    }
  ]
}
```

---

### 3. 个性化推荐（CF）

- **路径**：`/api/client/book/recommend/personal/`
- **方法**：`GET`
- **权限**：需登录
- **响应**：同上，返回为该用户定制的书单

---

## 前端接入

### 行为埋点（3个时机）

```javascript
// api/behavior.js（新增）
import axios from 'axios'

export const recordBehavior = (bookId, behaviorType) => {
  return axios.post('/api/client/book/behavior/record/', {
    bookId,
    behaviorType
  })
}
```

**触发时机：**

```javascript
// views/client/BookDetail.vue
// 进入详情页时，记录浏览行为
onMounted(() => {
  if (store.getters.isLoggedIn) {
    recordBehavior(bookId, 1)  // 浏览
  }
})

// 点击收藏按钮时
const handleFavorite = () => {
  recordBehavior(bookId, 2)  // 收藏
}

// views/client/BuyPage.vue
// 下单成功后
const handleOrderSuccess = () => {
  recordBehavior(bookId, 3)  // 购买
}
```

### 书籍详情页：相似推荐

```javascript
// views/client/BookDetail.vue
import { getSimilarBooks } from '@/api/book'

const similarBooks = ref([])

onMounted(async () => {
  const res = await getSimilarBooks(bookId)
  similarBooks.value = res.data.data
})
```

模板中展示：

```html
<div v-if="similarBooks.length > 0">
  <h3>你可能还喜欢</h3>
  <el-row :gutter="16">
    <el-col v-for="book in similarBooks" :key="book.id" :span="6">
      <BookCard :book="book" />
    </el-col>
  </el-row>
</div>
```

### 首页：个性化推荐

```javascript
// views/client/Home.vue
import { getPersonalRecommend } from '@/api/book'

const personalBooks = ref([])

onMounted(async () => {
  if (store.getters.isLoggedIn) {
    const res = await getPersonalRecommend()
    personalBooks.value = res.data.data
  }
})
```

---

## 完整数据流

```
[用户操作]
    ↓ 进入书籍详情页
前端调用 POST /behavior/record/ { bookId, behaviorType: 1 }
    ↓
后端写入 tb_user_behavior（user_id, book_id, score=1.0）

    ↓ 每隔 1 小时
定时任务 run_cb_task()
    ├── 读取所有上架书籍的标题+描述+标签
    ├── TF-IDF 向量化 → 余弦相似度矩阵
    └── 写入 tb_recommendation（source_id=book_id, rec_type='cb', book_ids=[...]）

定时任务 run_cf_task()
    ├── 读取 tb_user_behavior 构建用户×书籍矩阵
    ├── 计算用户相似度 → 汇总推荐书单
    └── 写入 tb_recommendation（source_id=user_id, rec_type='cf', book_ids=[...]）

    ↓ 用户请求推荐
GET /book/similar/<book_id>/   → 查 tb_recommendation (rec_type='cb')
GET /book/recommend/personal/  → 查 tb_recommendation (rec_type='cf')
                               → 不足时热门兜底 (rec_type='hot', source_id=0)
```

---

## 注意事项

1. **首次部署**：服务启动后定时任务会在 1 小时后第一次运行，可手动调用 `run_cb_task()` 和 `run_cf_task()` 触发初始化计算
2. **数据量限制**：当书籍超过 5000 本或用户超过 10000 时，矩阵计算耗时会明显增加，建议届时迁移到 Redis 存储推荐结果并优化计算方式
3. **中文处理**：使用字符级 ngram 向量化，无需额外安装分词库，适合轻量部署
4. **冷启动**：新用户 → 热门兜底；新书 → 上架后下次定时任务自动纳入计算