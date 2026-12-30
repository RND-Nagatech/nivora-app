const resetButton = document.getElementById('reset-demo');
const demoFrame = document.getElementById('flutter-demo');
resetButton?.addEventListener('click', () => {
  demoFrame.src = 'flutter-demo/?reset=' + Date.now();
});

const stories = [...document.querySelectorAll('.story-step')];
const storyImages = [
  'assets/flutter-products.png',
  'assets/flutter-consignments.png',
  'assets/flutter-sales.png',
  'assets/flutter-reports.png',
];
const storyNames = ['Produk', 'Penitipan', 'Penjualan', 'Laporan'];
stories.forEach((story, index) => {
  const heading = story.querySelector('h3');
  const button = document.createElement('button');
  button.type = 'button';
  button.className = 'story-select';
  button.textContent = heading.textContent;
  heading.replaceChildren(button);
  button.addEventListener('click', () => {
    stories.forEach((item, i) => item.classList.toggle('is-active', i === index));
    document.getElementById('story-image').src = storyImages[index];
    document.getElementById('story-caption').textContent =
      String(index + 1).padStart(2, '0') + ' / 04 · ' + storyNames[index];
  });
});
