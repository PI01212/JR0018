$headers = @{
    "Accept" = "application/json, text/plain, */*"
    "Authorization" = "Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ0b2tlbl90eXBlIjoiYWNjZXNzIiwiZXhwIjoxNzcyNDUxMTAxLCJpYXQiOjE3NzIzNjQ3MDEsImp0aSI6IjNkMDc1NTBkNmQ3MDRjMjViMTIwNTJhNTg5NmVkMGFhIiwidXNlcl9pZCI6Mn0.tmwTGsRNHb8ROw5rJOGDlH17d67j-MioS1-9Pb-JQDU"
    "Content-Type" = "application/json"
}

$body = @{
    title = "11"
    originalPrice = 11
    sellPrice = 11
    description = "11111"
    takeType = "1"
    tagIds = @(1)
    imageUrls = @("/media/books/41782ba9-e54b-4b86-93de-12c1b5c8ece1_.png")
} | ConvertTo-Json

Invoke-WebRequest -Uri "http://localhost:8001/api/client/book/publish/" -Method POST -Headers $headers -Body $body