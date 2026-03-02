import axios from 'axios'

const service = axios.create({
  baseURL: 'http://localhost:8000/api',
  timeout: 10000,
  withCredentials: true
})

service.interceptors.request.use(
  config => {
    console.log('Request:', config.method?.toUpperCase(), config.url)
    const token = localStorage.getItem('token')
    if (token) {
      config.headers['Authorization'] = `Bearer ${token}`
      console.log('Token added to request:', token.substring(0, 20) + '...')
    }
    return config
  },
  error => {
    console.log('Request error:', error)
    return Promise.reject(error)
  }
)

service.interceptors.response.use(
  response => {
    console.log('Response:', response.status, response.data)
    return response.data
  },
  error => {
    console.log('Response error:', error)
    console.log('Error response:', error.response)
    console.log('Error message:', error.message)
    return Promise.reject(error)
  }
)

export default service