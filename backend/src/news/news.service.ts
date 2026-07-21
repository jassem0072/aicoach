import { Injectable } from '@nestjs/common';

export interface NewsArticle {
  id: string;
  imageUrl: string;
  category: string;
  title: string;
  excerpt: string;
  publishedAt: string;
}

@Injectable()
export class NewsService {
  private readonly rss2jsonUrl = 'https://api.rss2json.com/v1/api.json?rss_url=http://feeds.bbci.co.uk/sport/football/rss.xml';

  private readonly fallbackNews: NewsArticle[] = [
    {
      id: '1',
      imageUrl: 'https://images.unsplash.com/photo-1574629810360-7efbbe195018?w=400',
      category: 'TACTICAL',
      title: 'New Hybrid Pressing Systems: Data reveals shifting trends in elite European play.',
      excerpt: 'Analysis of pressing patterns across top European leagues.',
      publishedAt: new Date().toISOString(),
    },
    {
      id: '2',
      imageUrl: 'https://images.unsplash.com/photo-1579952363873-27f3bade9f55?w=400',
      category: 'SCOUTING',
      title: "The 'Next Modric'? Deep-dive into Balkan youth league statistical anomalies.",
      excerpt: 'Emerging talent from Balkan youth academies.',
      publishedAt: new Date(Date.now() - 3600000).toISOString(),
    },
    {
      id: '3',
      imageUrl: 'https://images.unsplash.com/photo-1522778119026-d647f0596c20?w=400',
      category: 'TRANSFER',
      title: 'Market Volatility: How performance data is dictating summer valuation spikes.',
      excerpt: 'Transfer market analysis for summer window.',
      publishedAt: new Date(Date.now() - 7200000).toISOString(),
    },
  ];

  async getNews(category?: string): Promise<NewsArticle[]> {
    try {
      const articles = await this.fetchFootballNews();

      if (category && category !== 'all') {
        return articles.filter(
          article => article.category.toLowerCase() === category.toLowerCase(),
        );
      }

      return articles;
    } catch (error) {
      console.error('Error fetching football news:', error);
      if (category && category !== 'all') {
        return this.fallbackNews.filter(
          news => news.category.toLowerCase() === category.toLowerCase(),
        );
      }
      return this.fallbackNews;
    }
  }

  private async fetchFootballNews(): Promise<NewsArticle[]> {
    const url = new URL(this.rss2jsonUrl);

    const response = await new Promise<{ status: number; data: any }>((resolve, reject) => {
      const http = url.protocol === 'https:' ? require('https') : require('http');

      const request = http.get(url.toString(), (res) => {
        let rawData = '';

        res.on('data', (chunk) => {
          rawData += chunk;
        });

        res.on('end', () => {
          try {
            const data = JSON.parse(rawData);
            console.log('RSS2JSON response status:', res.statusCode, 'data status:', data.status);
            resolve({ status: res.statusCode, data });
          } catch (e) {
            console.error('JSON parse error:', e, 'rawData length:', rawData.length);
            reject(new Error('Invalid JSON response'));
          }
        });
      });

      request.on('error', (e) => {
        console.error('HTTP request error:', e);
        reject(e);
      });

      request.setTimeout(10000, () => {
        request.destroy();
        reject(new Error('Request timeout'));
      });
    });

    if (response.status !== 200 || response.data.status !== 'ok' || !response.data.items) {
      throw new Error('Invalid RSS response');
    }

    return response.data.items
      .filter((item: any) => item.title && item.link)
      .map((item: any, index: number): NewsArticle => {
        const detectedCategory = this.detectCategory(item.title, item.categories || [], item.link);
        return {
          id: `bbc-${index}-${Date.now()}`,
          imageUrl: this.extractImage(item),
          category: detectedCategory,
          title: item.title,
          excerpt: item.description || item.content || item.title,
          publishedAt: item.pubDate || new Date().toISOString(),
        };
      });
  }

  private detectCategory(title: string, categories: string[], link: string): string {
    const text = `${title} ${categories.join(' ')} ${link}`.toLowerCase();

    if (
      text.includes('transfer') ||
      text.includes('signs') ||
      text.includes('contract') ||
      text.includes('move') ||
      text.includes('bid') ||
      text.includes('deal')
    ) {
      return 'TRANSFER';
    }

    if (
      text.includes('tactic') ||
      text.includes('formation') ||
      text.includes('analysis') ||
      text.includes('strategy') ||
      text.includes('press') ||
      text.includes('xg') ||
      text.includes('expected')
    ) {
      return 'TACTICAL';
    }

    if (
      text.includes('scout') ||
      text.includes('young') ||
      text.includes('academy') ||
      text.includes('youth') ||
      text.includes('prospect') ||
      text.includes('talent')
    ) {
      return 'SCOUTING';
    }

    return 'NEWS';
  }

  private extractImage(item: any): string {
    if (item.thumbnail) return item.thumbnail;
    if (item.enclosure?.link) return item.enclosure.link;
    if (item['media:thumbnail']?.['$']?.url) return item['media:thumbnail']['$'].url;
    return 'https://images.unsplash.com/photo-1574629810360-7efbbe195018?w=400';
  }
}
