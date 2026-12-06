import 'sites_data_extra.dart';

/// Catálogo de sitios conocidos para autocompletado.
/// Solo nombres base, sin .com / http / www. Contiene más de 500 sitios de los más usados.
const kKnownSites = [
  // ─── REDES SOCIALES Y COMUNICACIÓN ─────────────────────────────────────────
  'facebook', 'instagram', 'twitter', 'x', 'linkedin', 'tiktok', 'pinterest', 
  'snapchat', 'reddit', 'tumblr', 'flickr', 'myspace', 'threads', 'mastodon', 
  'bluesky', 'discord', 'telegram', 'whatsapp', 'messenger', 'skype', 'zoom', 
  'teams', 'slack', 'viber', 'line', 'wechat', 'qq', 'sinaweibo', 'vk', 'ok',
  'clubhouse', 'twitch', 'kick', 'rumble', 'vimeo', 'dailymotion', 'bilibili',

  // ─── MOTORES DE BÚSQUEDA Y PORTALES ───────────────────────────────────────
  'google', 'yahoo', 'bing', 'duckduckgo', 'baidu', 'yandex', 'ecosia', 'ask', 
  'aol', 'naver', 'daum', 'goo', 'rambler', 'seznam', 'msn', 'excite', 'lycos',

  // ─── PRODUCTIVIDAD Y CORREO ───────────────────────────────────────────────
  'gmail', 'outlook', 'hotmail', 'yahoo', 'icloud', 'protonmail', 'proton', 
  'tutanota', 'zoho', 'gmx', 'mail', 'yandexmail', 'fastmail', 'hey', 'skiff',
  'notion', 'obsidian', 'evernote', 'keep', 'todoist', 'ticktick', 'trello', 
  'asana', 'jira', 'confluence', 'monday', 'clickup', 'linear', 'basecamp', 
  'wrike', 'miro', 'mural', 'figma', 'canva', 'adobe', 'creativecloud', 
  'behance', 'dribbble', 'pinterest', 'lucidchart', 'excalidraw',

  // ─── DESARROLLO, INFRAESTRUCTURA Y HOSTING ─────────────────────────────────
  'github', 'gitlab', 'bitbucket', 'stackoverflow', 'stackexchange', 'superuser', 
  'serverfault', 'coderanch', 'w3schools', 'mdn', 'dev', 'medium', 'hashnode',
  'devpost', 'producthunt', 'hackernews', 'ycombinator', 'sourceforge', 'codepen', 
  'jsfiddle', 'jsbin', 'codesandbox', 'stackblitz', 'replit', 'gitpod', 'glitch',
  'cloudflare', 'digitalocean', 'aws', 'amazonwebservices', 'azure', 'heroku', 
  'vercel', 'netlify', 'supabase', 'firebase', 'render', 'railway', 'fly', 
  'linode', 'vultr', 'ovh', 'hostinger', 'bluehost', 'godaddy', 'namecheap', 
  'domain', 'porkbun', 'gandi', 'hover', 'squarespace', 'wix', 'wordpress', 
  'joomla', 'drupal', 'ghost', 'webflow', 'shopify', 'magento', 'bigcommerce',
  'woocommerce', 'prestashop', 'algolia', 'elastic', 'mongodb', 'redis', 
  'planetscale', 'neon', 'cockroachlabs', 'datadog', 'newrelic', 'sentry', 
  'logrocket', 'postman', 'hoppscotch', 'insomnia', 'swagger', 'docker', 
  'kubernetes', 'hashicorp', 'terraform', 'ansible', 'jenkins', 'circleci', 
  'travisci', 'githubactions', 'sonarcloud', 'sonarqube', 'npm', 'npmjs', 
  'yarnpkg', 'pnpm', 'nuget', 'pypi', 'maven', 'gradle', 'packagist', 'rubygems', 
  'pub', 'pubdev', 'flutter', 'dart', 'kotlin', 'android', 'apple', 'swift', 'nvidia',

  // ─── INTELIGENCIA ARTIFICIAL Y CIENCIA DE DATOS ────────────────────────────
  'openai', 'chatgpt', 'anthropic', 'claude', 'perplexity', 'gemini', 'deepmind', 
  'huggingface', 'kaggle', 'midjourney', 'stability', 'stablediffusion', 
  'runwayml', 'elevenlabs', 'replicate', 'pinecone', 'weaviate', 'milvus', 
  'qdrant', 'langchain', 'llama', 'ollama', 'mistral', 'cohere', 'groq',

  // ─── ENTRETENIMIENTO Y STREAMING (VIDEO, MÚSICA, PODCASTS) ──────────────────
  'youtube', 'netflix', 'spotify', 'disney', 'disneyplus', 'max', 'hbomax', 
  'primevideo', 'amazonprime', 'hulu', 'paramountplus', 'apple-tv', 'appletv', 
  'peacocktv', 'crunchyroll', 'funimation', 'hidive', 'plutotv', 'vix', 'rtve',
  'soundcloud', 'deezer', 'tidal', 'apple-music', 'applemusic', 'amazonmusic', 
  'pandora', 'audiomack', 'bandcamp', 'mixcloud', 'tunein', 'iheart', 'podcasts',

  // ─── VIDEOJUEGOS Y PLATAFORMAS ─────────────────────────────────────────────
  'steam', 'epicgames', 'playstation', 'psn', 'xbox', 'nintendo', 'twitch', 
  'roblox', 'minecraft', 'ea', 'origin', 'ubisoft', 'uplay', 'gog', 'itch', 
  'blizzard', 'battle-net', 'battlenet', 'riotgames', 'leagueoflegends', 
  'valorant', 'fortnite', 'pubg', 'discord', 'speedrun', 'nexusmods', 'moddb',
  'chess', 'lichess', 'ign', 'gamespot', 'kotaku', 'polygon', 'eurogamer',

  // ─── FINANZAS, BANCA, FINTECH Y CRIPTOMONEDAS ──────────────────────────────
  'paypal', 'stripe', 'stripe-com', 'square', 'block', 'wise', 'revolut', 'payoneer', 
  'skrill', 'neteller', 'westernunion', 'moneygram', 'remitly', 'worldremit',
  'coinbase', 'binance', 'kraken', 'kucoin', 'gateio', 'okx', 'bybit', 'mexc', 
  'bitfinex', 'bittrex', 'gemini-crypto', 'metamask', 'phantom', 'ledger', 'trezor',
  'etherscan', 'bscscan', 'solscan', 'coingecko', 'coinmarketcap', 'tradingview',
  'yahoo-finance', 'bloomberg', 'reuters', 'investing', 'marketwatch', 'cnbc',
  'mercadopago', 'mercadolibre', 'nubank', 'uala', 'nequi', 'daviplata', 'bancolombia', 
  'bancoagrario', 'bogota', 'davivienda', 'bbva', 'santander', 'itau', 'bradesco', 
  'banamex', 'banorte', 'interbank', 'bcp', 'bcp-com', 'banco-general', 'bi', 
  'banco-industrial', 'interbanco', 'banrural', 'gandt', 'gyt', 'bam', 'promerica', 'bac', 
  'baccredomatic', 'chase', 'bankofamerica', 'wellsfargo', 'citibank', 'hsbc',

  // ─── COMERCIO ELECTRÓNICO, TIENDAS Y LOGÍSTICA ─────────────────────────────
  'amazon', 'ebay', 'aliexpress', 'alibaba', 'walmart', 'target', 'bestbuy', 
  'homedepot', 'lowes', 'costco', 'samsclub', 'ikea', 'wayfair', 'overstock', 
  'etsy', 'wish', 'shein', 'temu', 'shopee', 'lazada', 'rakuten', 'taobao', 
  'tmall', 'jd', 'mercadolibre', 'olx', 'craigslist', 'ebaykleinanzeigen',
  'fedex', 'ups', 'dhl', 'usps', 'royalmail', 'correos', 'envia', 'interrapidisimo', 
  'servientrega', 'coordinadora', 'aeropost', 'courrier',

  // ─── ALMACENAMIENTO EN LA NUBE Y COMPARTICIÓN DE ARCHIVOS ──────────────────
  'dropbox', 'drive', 'googledrive', 'onedrive', 'icloud-drive', 'box', 'mega', 
  'pcloud', 'mediafire', 'wetransfer', 'sendspace', 'zippyshare', '4shared', 
  'rapidgator', 'uploaded', 'turbobit', 'filefactory', 'uptobox', 'gofile',

  // ─── EDUCACIÓN, CIENCIA, APRENDIZAJE Y DOCUMENTACIÓN ──────────────────────
  'wikipedia', 'wikimedia', 'wiktionary', 'coursera', 'edx', 'udemy', 'udacity', 
  'platzi', 'crehana', 'domestika', 'linkedin-learning', 'skillshare', 'khanacademy', 
  'duolingo', 'babbel', 'memrise', 'rosettastone', 'busuu', 'quizlet', 'kahoot',
  'codecademy', 'freecodecamp', 'sololearn', 'datacamp', 'scrimba', 'frontendmentor',
  'leetcode', 'hackerrank', 'codewars', 'topcoder', 'codeforces', 'atcoder',
  'researchgate', 'academia', 'sciencedirect', 'springer', 'ieee', 'arxiv', 
  'google-scholar', 'scholar', 'nature', 'scienceorg', 'nasa', 'spacex',

  // ─── NOTICIAS, MEDIOS Y PUBLICACIONES ──────────────────────────────────────
  'nytimes', 'washingtonpost', 'theguardian', 'bbc', 'cnn', 'reuters', 'apnews', 
  'bloomberg', 'forbes', 'fortune', 'economist', 'wsj', 'ft', 'time', 'newsweek', 
  'nationalgeographic', 'discovery', 'history', 'bbc-mundo', 'elpais', 'elmundo', 
  'lavanguardia', 'abc-es', 'infobae', 'cnn-espanol', 'bbc-news',

  // ─── VIAJES, MAPAS Y ESTILO DE VIDA ────────────────────────────────────────
  'booking', 'airbnb', 'expedia', 'tripadvisor', 'trivago', 'kayak', 'skyscanner', 
  'agoda', 'hotels', 'hostelworld', 'uber', 'lyft', 'cabify', 'didiglobal', 'bolt', 
  'maps', 'googlemaps', 'openstreetmap', 'waze', 'yelp', 'foursquare', 

  // ─── OTROS SERVICIOS Y PLATAFORMAS POPULARES ───────────────────────────────
  'linktree', 'bitly', 'tinyurl', 'rebrandly', 'owly', 'buffer', 'hootsuite', 
  'later', 'sproutsocial', 'mailchimp', 'sendinblue', 'brevo', 'getresponse', 
  'aweber', 'constantcontact', 'hubspot', 'salesforce', 'zendesk', 'intercom', 
  'drift', 'typeform', 'jotform', 'surveymonkey', 'google-forms', 'qualtrics',
  'patreon', 'onlyfans', 'substack', 'medium', 'vocal', 'wattpad', 'goodreads', 
  'imdb', 'rottentomatoes', 'metacritic', 'letterboxd', 'myanimelist', 'anilist',
  'genius', 'azlyrics', 'musixmatch', 'shazam', 'soundcloud', 'mixcloud',
  'archive', 'waybackmachine', 'giphy', 'tenor', 'imgur', 'gfycat', 'unsplash', 
  'pexel', 'pixabay', 'shutterstock', 'istockphoto', 'gettyimages', 'adobe-stock',
  'speedtest', 'fast-com', 'downforeveryoneorjustme', 'downdetector', 'isalive',
  'canibepushed', 'caniuse', 'bundlephobia', 'packagephobia', 'regex101', 'regexr',
  'jsonlint', 'jsoneditoronline', 'jwt-io', 'cyberchef', 'virustotal', 'shodan',
  'exploit-db', 'hackthebox', 'tryhackme', 'portswigger', 'owasp',

  // ─── MARCAS Y SERVICIOS QUE FALTABAN ─────────────────────────────────────
  'microsoft', 'live', 'office', 'samsung', 'xiaomi', 'huawei', 'motorola', 'oppo',
  'lenovo', 'dell', 'hp', 'asus', 'acer', 'capcut', 'youtubemusic', 'colab',
  'blogger', 'kofi', 'buymeacoffee', 'didi', 'ifood', 'copa', 'afip', 'genshin',

  // ─── AMPLIACIÓN ───────────────────────────────────────────────────────────
  ...kExtraSites,
];

/// Normaliza entrada: quita protocolo, www, TLD y espacios
String normalizeSite(String raw) {
  var s = raw.trim().toLowerCase();
  s = s.replaceAll(RegExp(r'^https?://'), '');
  s = s.replaceAll(RegExp(r'^www\.'), '');
  s = s.replaceAll(RegExp(r'\.[a-z]{2,}(/.*)?$'), '');
  return s;
}

/// Devuelve sugerencias ordenadas por relevancia eliminando duplicados
List<String> suggestSites(String query) {
  if (query.isEmpty) return [];
  final q = query.toLowerCase();
  
  final starts = kKnownSites.where((s) => s.startsWith(q)).toList();
  final contains = kKnownSites.where((s) => !s.startsWith(q) && s.contains(q)).toList();
  
  // LinkedHashSet para mantener el orden de prioridad (starts primero) y remover duplicados
  final uniqueSuggestions = <String>{...starts, ...contains};
  
  return uniqueSuggestions.take(5).toList();
}