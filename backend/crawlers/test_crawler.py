import httpx
from bs4 import BeautifulSoup

# 크롤링 대상
url = "https://quotes.toscrape.com/"

# 웹페이지 요청
response = httpx.get(url, timeout = 10.0, follow_redirects=True)

# HTTP 요청 실패 시 
response.raise_for_status()
print("HTTP 상태 코드 : ", response.status_code)

# HTML 분석하기
soup = BeautifulSoup(response.text, "html.parser")



