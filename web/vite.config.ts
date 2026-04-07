import tailwindcss from '@tailwindcss/vite';
import { sveltekit } from '@sveltejs/kit/vite';
import { defineConfig } from 'vite';

export default defineConfig({
	plugins: [tailwindcss(), sveltekit()],

	server: {
		fs: {
			// Allow serving files from the project root for JSON data imports
			allow: ['..']
		}
	},

	// JSON files in $lib/data/ are importable by default via Vite's JSON support
	json: {
		stringify: false
	}
});
